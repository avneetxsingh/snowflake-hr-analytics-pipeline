# Snowflake HR Analytics Pipeline

An automated incremental ELT pipeline using Snowflake, Azure Blob Storage, Streams, Tasks, CDC, SCD Type 1 & Type 2, and Medallion Architecture for HR analytics.

## Current status

Project scaffold. All nine numbered SQL files are intentionally empty and ready to be filled in. No pipeline SQL is implemented in this structure yet.

## Repository structure

```text
snowflake-hr-analytics-pipeline/
├── data/
├── sql/
│   ├── 01_environment_setup.sql
│   ├── 02_storage_integration.sql
│   ├── 03_create_tables.sql
│   ├── 04_data_ingestion.sql
│   ├── 05_scd_type1.sql
│   ├── 06_streams.sql
│   ├── 07_scd_type2.sql
│   ├── 08_tasks.sql
│   └── 09_data_quality_tests.sql
├── docs/
│   └── SETUP.md
├── screenshots/
├── .env.example
├── render_sql.py
├── README.md
├── LICENSE
└── .gitignore
```

Use `data/` for approved synthetic sample data and `screenshots/` for images with private values removed. Empty folders are retained with `.gitkeep` files.

## Configuration and execution

Copy `.env.example` to a local `.env`, fill in the Azure tenant ID and storage URL, then run:

```powershell
python render_sql.py
```

The renderer writes configured copies under `.rendered/sql/` without executing SQL. Keep `.env` and `.rendered/` private; both are ignored by Git. Snowflake SQL does not automatically read `.env` files.

See [setup instructions](docs/SETUP.md) for prerequisites, run order, and existing-object behavior. In Snowflake, keep populated configuration and rendered SQL in a private workspace outside the public Git workspace.

## License

[MIT](LICENSE).
