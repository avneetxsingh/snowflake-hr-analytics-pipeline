"""Deterministic sample-data reference model. This does not execute Snowflake SQL."""
from __future__ import annotations

import csv
from datetime import date
from decimal import Decimal
from pathlib import Path

BUSINESS_FIELDS = (
    'first_name', 'last_name', 'department', 'job_title', 'city',
    'annual_salary', 'hire_date', 'employment_status',
)


def clean(row):
    """Apply the published cleaning contract to a CSV record."""
    value = {k: v.strip() for k, v in row.items()}
    value['employee_id'] = int(value['employee_id'])
    value['annual_salary'] = Decimal(value['annual_salary']).quantize(Decimal('.01'))
    value['hire_date'] = date.fromisoformat(value['hire_date'])
    value['effective_date'] = date.fromisoformat(value['effective_date'])
    value['employment_status'] = value['employment_status'].upper()
    if value['annual_salary'] < 0:
        raise ValueError('Negative salary')
    if value['effective_date'] < value['hire_date']:
        raise ValueError('Effective date precedes hire date')
    if value['employment_status'] not in ('ACTIVE', 'TERMINATED'):
        raise ValueError('Unsupported employment status')
    return value


class ReferencePipeline:
    """Model chronological upsert batches and one CDC consumption per batch."""
    def __init__(self):
        self.silver = {}
        self.gold = []
        self.loaded_files = set()
        self.bronze_rows = 0

    def apply_file(self, path):
        path = Path(path)
        if path.name in self.loaded_files:
            return {'new': 0, 'changed': 0, 'unchanged': 0, 'replayed': True}
        with path.open(encoding='utf-8') as source:
            rows = [clean(row) for row in csv.DictReader(source)]
        self.bronze_rows += len(rows)
        changes = {'new': 0, 'changed': 0, 'unchanged': 0, 'replayed': False}
        for row in rows:
            key = row['employee_id']
            old = self.silver.get(key)
            if old is None:
                changes['new'] += 1
            elif row['effective_date'] >= old['effective_date'] and any(
                old[field] != row[field] for field in BUSINESS_FIELDS
            ):
                changes['changed'] += 1
                for version in self.gold:
                    if version['employee_id'] == key and version['is_current']:
                        version['end_date'] = row['effective_date']
                        version['is_current'] = False
            else:
                changes['unchanged'] += 1
                continue
            self.silver[key] = dict(row)
            self.gold.append({
                **row, 'start_date': row['effective_date'],
                'end_date': None, 'is_current': True, 'source_file': path.name,
            })
        self.loaded_files.add(path.name)
        return changes

    def metrics(self):
        active = [v for v in self.silver.values() if v['employment_status'] == 'ACTIVE']
        return {
            'bronze_rows': self.bronze_rows,
            'silver_rows': len(self.silver),
            'gold_versions': len(self.gold),
            'gold_current_versions': sum(v['is_current'] for v in self.gold),
            'gold_expired_versions': sum(not v['is_current'] for v in self.gold),
            'active_employees': len(active),
            'current_annual_payroll_usd': str(sum(v['annual_salary'] for v in active)),
        }

    def payroll_as_of(self, as_of):
        return sum((v['annual_salary'] for v in self.gold
                    if v['start_date'] <= as_of
                    and (v['end_date'] is None or as_of < v['end_date'])
                    and v['employment_status'] == 'ACTIVE'), Decimal('0'))


def build_reference(root):
    pipeline = ReferencePipeline()
    batches = []
    for path in sorted((Path(root) / 'data').glob('employees_*.csv')):
        batches.append({'batch': path.stem, **pipeline.apply_file(path), **pipeline.metrics()})
    return pipeline, batches


if __name__ == '__main__':
    import json
    _, results = build_reference(Path(__file__).resolve().parents[1])
    print(json.dumps({'engine': 'local_reference_model_not_snowflake', 'batches': results}, indent=2))
