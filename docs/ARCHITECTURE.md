# Architecture

```mermaid
flowchart LR
  CSV[Incremental synthetic HR CSVs] --> BLOB[Private Azure Blob container]
  BLOB -->|Storage integration + external stage| BRONZE[BRONZE.EMPLOYEE_STG
Raw values + source metadata]
  BRONZE -->|TRY casts + validation + ROW_NUMBER| VIEW[SILVER.VW_EMPLOYEE_CLEAN]
  VIEW -->|SCD Type 1 MERGE| SILVER[SILVER.EMPLOYEE_SILVER
Current employee state]
  SILVER --> STREAM[SILVER.EMPLOYEE_STREAM
Standard CDC]
  STREAM -->|One explicit transaction| PROC[GOLD.PROCESS_SCD2]
  PROC --> GOLD[GOLD.DIM_EMPLOYEE
Effective-dated versions]
  GOLD --> ANALYTICS[Headcount + point-in-time annual payroll]
```

```mermaid
flowchart LR
  ROOT[TASK_LOAD_BRONZE
Every 2 minutes] --> S[TASK_PROCESS_SILVER]
  S --> G[TASK_PROCESS_GOLD
When stream may contain data]
```

The root uses warehouse-backed scheduled Tasks; this project does not deploy Snowpipe, Azure Data Factory, dbt, or an external orchestration service. The two-minute interval is a configuration, not a measured latency guarantee.

The Gold procedure reads the same stream window for its update and insert statements inside one explicit transaction. Commit advances the stream offset; rollback preserves it for retry. SELECT inspection does not consume the stream. [Snowflake stream semantics](https://docs.snowflake.com/en/user-guide/streams-intro).
