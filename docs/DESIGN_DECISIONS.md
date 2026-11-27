# Technical design decisions

| Decision | Reason | Tradeoff |
|---|---|---|
| Azure Blob as the landing zone | Separates source delivery from warehouse processing; immutable filenames make replay auditable | Requires Azure tenant consent/RBAC and a file arrival contract |
| Storage integration rather than inline tokens | Keeps the SQL free of SAS tokens/account keys; container scope is explicit | An administrator must authorize the generated Snowflake identity |
| Bronze source values as VARCHAR | Preserves malformed source values for inspection and keeps ingestion separate from cleaning | More parsing and validation in Silver; not a quarantine workflow |
| Typed Silver SCD Type 1 table | One current employee state for operational analytics; null-safe comparisons suppress no-op updates | Previous values are overwritten in Silver, so Gold must consume changes promptly |
| Latest-record cleaning view | Resolves repeated employee records by effective date, load time, and filename | Scans accumulated Bronze; exact source-row ties remain unresolved |
| Standard stream on Silver | Exposes inserts, update pairs, and physical deletes after business transformations | Captures net changes between offsets, not a complete immutable event log |
| Transactional SCD Type 2 procedure | Expires old rows, inserts replacement versions, and advances the stream in one commit | Requires single-consumer discipline and chronological batch processing |
| Half-open date intervals | `[START_DATE, END_DATE)` avoids double-counting at date boundaries | DATE granularity cannot express multiple distinct changes within one day |
| Dependent Snowflake Tasks | Keeps the small pipeline inside Snowflake with explicit Bronze → Silver → Gold ordering | Two-minute polling uses warehouse compute; quality checks are not automatic gates |
| Gold `STREAM_HAS_DATA` guard | Avoids unnecessary Gold work when no changes are reported | Can return true without producing rows; the procedure must tolerate an empty stream |

## Business semantics

The key is `EMPLOYEE_ID`. A promotion, location change, salary change, or termination changes business state. A newer `EFFECTIVE_DATE` alone does not create history. All eight descriptive fields in the MERGE comparison are tracked.

`IS_CURRENT` means the latest stored version, not that an employee is active. A terminated employee can be current and must be excluded explicitly from active-headcount/payroll queries. Absence from an incremental file does not imply deletion.

The stream also supports a standalone physical Silver DELETE: the current Gold version is closed using processing `CURRENT_DATE()`. This branch is distinct from source termination and is not exercised by the three CSV batches.

See [Streams](https://docs.snowflake.com/en/user-guide/streams-intro) and [task graph semantics](https://docs.snowflake.com/en/user-guide/tasks-graphs) for the platform behaviors on which this design depends.
