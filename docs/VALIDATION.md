# Validation and execution evidence

Evidence was reviewed on **November 27, 2026**, using the existing Snowflake implementation and the three bundled synthetic CSV batches. Account identifiers and credentials are omitted.

## Live final-state metrics

The eight-metric read-only query completed at **5:59:38 PM America/New_York**. All actual values matched the expected values derived independently from the sample batches.

| Metric | Expected | Observed | Result |
|---|---:|---:|---|
| Bronze source rows | 46 | 46 | PASS |
| Silver employees | 34 | 34 | PASS |
| Gold versions | 43 | 43 | PASS |
| Current Gold versions | 34 | 34 | PASS |
| Expired Gold versions | 9 | 9 | PASS |
| Active employees | 33 | 33 | PASS |
| Current annual payroll USD | 2,533,500 | 2,533,500 | PASS |
| Annual payroll as of November 25, 2026 USD | 2,290,000 | 2,290,000 | PASS |

The original historical-payroll query also produced the following cropped screenshot. It shows the result of a real Snowflake query, not a recreated UI. [Screenshot provenance](../screenshots/README.md).

![Observed November 25 annual payroll of 2290000.00](../screenshots/payroll-as-of-20261125.jpg)

## Live data-quality invariants

The read-only checks completed at **6:05:52 PM America/New_York**: **14 checks passed, 0 violations**. A summary query returned `TOTAL_CHECKS = 14`, `PASSED_CHECKS = 14`, `VIOLATIONS = 0`.

Checks covered raw employee keys, employee/file duplicates, salary validity, date/status validity, Silver key uniqueness and typed values, Gold surrogate-key uniqueness, one current version per employee, current-flag/date consistency, positive validity intervals, non-overlapping history, Silver/Gold attribute reconciliation, nonempty Silver, and an empty consumed stream.

The result-level [quality evidence CSV](evidence/data_quality_checks.csv) and [metric evidence CSV](evidence/final_metrics.csv) are transcriptions of the observed query grids. They are not claimed to be native Snowflake CSV downloads. Equivalent SELECTs are committed in [SQL file 09](../sql/09_data_quality_tests.sql).

## Live task history

At **6:06:45 PM America/New_York**, the prior 24-hour task-history query returned:

| Task | State | Runs |
|---|---|---:|
| TASK_LOAD_BRONZE | FAILED | 2 |
| TASK_LOAD_BRONZE | SUCCEEDED | 2 |
| TASK_PROCESS_SILVER | SUCCEEDED | 2 |
| TASK_PROCESS_GOLD | SUCCEEDED | 2 |

The two earlier Bronze failures reported error `002003`: the unqualified `HR_CSV_FORMAT` was missing or not authorized in that execution context. The integration script includes the existing repair that explicitly binds the stage to `EMPLOYEE_DB.BRONZE.HR_CSV_FORMAT`. Successful stage runs are observed; this is not proof of sustained, unattended scheduled operation.

## Local automated checks

`python -m unittest discover -s tests -v` passes **8 tests** covering all three batch outcomes, payroll date boundaries, replay behavior, unchanged records, employee 1001's three contiguous versions, termination semantics, non-overlapping history, and rejection of invalid values.

These tests exercise a **local reference model** over the bundled CSVs. They do not connect to Snowflake or execute the SQL. [Expected snapshots](expected/) omit generated surrogate keys and runtime timestamps.

A Snowflake-dialect SQL parser was also used for static review. It raised no syntax exceptions for the packaged scripts, but several platform-specific statements were retained as unparsed command wrappers. This check is not a Snowflake compiler or deployment test.

## Limits of the evidence

- Read-only queries were run against the existing live tables. The packaged DDL, COPY, MERGE, procedure definitions/calls, and task activation commands were not redeployed during this review.
- Fresh-account reproduction, failure injection/rollback testing, physical DELETE processing, late-arriving corrections, and same-day change handling remain unverified cloud scenarios.
- Expected intermediate batch checkpoints come from the fixtures/reference model. Only the final live metrics and listed quality/task results were independently observed during this review.
