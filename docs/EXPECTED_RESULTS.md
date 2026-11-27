# Batch walkthrough and expected results

These results come from the supplied synthetic CSVs and the documented one-batch-at-a-time contract. The reference snapshots in [expected/](expected/) are generated locally; they are not exported Snowflake tables. Live final-state evidence is listed separately in [VALIDATION.md](VALIDATION.md).

| Batch | Bronze cumulative | New | Changed | Unchanged | Silver | Gold total | Gold expired | Active | Annual payroll USD |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 2026-11-25 | 30 | 30 | 0 | 0 | 30 | 30 | 0 | 30 | 2,290,000 |
| 2026-11-26 | 38 | 2 | 5 | 1 | 32 | 37 | 5 | 32 | 2,466,500 |
| 2026-11-27 | 46 | 2 | 4 | 2 | 34 | 43 | 9 | 33 | 2,533,500 |

## Representative changes

- Batch two changes employees 1001-1005 and adds 1031-1032. Employee 1006's unchanged business attributes do not create history merely because the effective date advances.
- Batch three changes 1001, 1007, 1008, and 1009 and adds 1033-1034. Two unchanged records do not produce new versions.
- A source termination is an update to employment status, not a physical delete.

## Employee 1001

| Valid from | Valid to (exclusive) | Job title | City | Salary USD | Current |
|---|---|---|---|---:|---|
| 2026-11-25 | 2026-11-26 | Software Engineer | Detroit | 87,500 | false |
| 2026-11-26 | 2026-11-27 | Senior Software Engineer | Detroit | 100,000 | false |
| 2026-11-27 | open | Senior Software Engineer | Seattle | 100,000 | true |

At the end of the demonstration, there are 34 current Gold versions, including one terminated employee, and 9 expired versions. The stream should be empty after the Gold commit. Re-running a completed Gold consumer without new CDC should add no versions; replay/failure scenarios should still be explicitly tested in a clean cloud deployment.

## Recompute expected artifacts

```bash
python scripts/reference_pipeline.py
python -m unittest discover -s tests -v
```

The reference model intentionally covers these clean, unique-key, chronological fixtures. It is not a Snowflake engine emulator or proof of arbitrary dirty-data/late-arrival behavior.
