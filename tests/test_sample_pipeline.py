"""Check sample contracts, replay behavior, and historical business outcomes."""
from datetime import date
from decimal import Decimal
from pathlib import Path
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'scripts'))
from reference_pipeline import build_reference, clean


class SamplePipelineTests(unittest.TestCase):
    def setUp(self):
        self.pipeline, self.batches = build_reference(ROOT)

    def test_each_batch_matches_expected_employee_history(self):
        self.assertEqual([v['silver_rows'] for v in self.batches], [30, 32, 34])
        self.assertEqual([v['gold_versions'] for v in self.batches], [30, 37, 43])
        self.assertEqual([v['changed'] for v in self.batches], [0, 5, 4])
        self.assertEqual([v['new'] for v in self.batches], [30, 2, 2])
        self.assertEqual([v['unchanged'] for v in self.batches], [0, 1, 2])

    def test_payroll_at_half_open_date_boundaries(self):
        self.assertEqual(self.pipeline.payroll_as_of(date(2026, 11, 24)), Decimal('0'))
        self.assertEqual(self.pipeline.payroll_as_of(date(2026, 11, 25)), Decimal('2290000'))
        self.assertEqual(self.pipeline.payroll_as_of(date(2026, 11, 26)), Decimal('2466500'))
        self.assertEqual(self.pipeline.payroll_as_of(date(2026, 11, 27)), Decimal('2533500'))

    def test_replaying_an_already_loaded_filename_is_a_noop(self):
        before = self.pipeline.metrics()
        result = self.pipeline.apply_file(ROOT / 'data' / 'employees_20261126.csv')
        self.assertTrue(result['replayed'])
        self.assertEqual(before, self.pipeline.metrics())

    def test_unchanged_later_snapshot_does_not_create_a_version(self):
        self.assertEqual(len([r for r in self.pipeline.gold if r['employee_id'] == 1006]), 1)

    def test_employee_1001_has_three_contiguous_versions(self):
        versions = [v for v in self.pipeline.gold if v['employee_id'] == 1001]
        self.assertEqual(len(versions), 3)
        self.assertEqual([v['start_date'] for v in versions], [date(2026, 11, d) for d in (25, 26, 27)])
        self.assertEqual([v['end_date'] for v in versions], [date(2026, 11, 26), date(2026, 11, 27), None])
        self.assertEqual(sum(v['is_current'] for v in versions), 1)

    def test_termination_is_retained_as_current_business_state(self):
        current = [v for v in self.pipeline.gold if v['employee_id'] == 1007 and v['is_current']]
        self.assertEqual(len(current), 1)
        self.assertEqual(current[0]['employment_status'], 'TERMINATED')
        self.assertEqual(self.pipeline.metrics()['active_employees'], 33)

    def test_no_overlapping_history_and_one_current_per_employee(self):
        for employee_id in self.pipeline.silver:
            history = sorted([v for v in self.pipeline.gold if v['employee_id'] == employee_id], key=lambda r: r['start_date'])
            self.assertEqual(sum(v['is_current'] for v in history), 1)
            for old, new in zip(history, history[1:]):
                self.assertLessEqual(old['end_date'], new['start_date'])

    def test_invalid_salary_and_dates_are_rejected(self):
        row = {'employee_id': '1', 'annual_salary': '-1', 'hire_date': '2026-01-01',
               'effective_date': '2026-11-25', 'employment_status': 'ACTIVE'}
        with self.assertRaises(ValueError):
            clean(row)
        row['annual_salary'] = '100'
        row['effective_date'] = '2025-01-01'
        with self.assertRaises(ValueError):
            clean(row)


if __name__ == '__main__':
    unittest.main()
