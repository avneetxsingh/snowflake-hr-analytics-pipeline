# SQL setup

These files organize the setup and validation statements from `LearningWorkspace/PracticeSCD.sql`. They do not yet implement incremental loading, Streams, Tasks, CDC, or SCD processing.

## Files and order

1. `01_database_and_storage_integration.sql`: database, Bronze/Silver/Gold schemas, Azure storage integration, and integration inspection.
2. `02_file_format_stage_and_validation.sql`: CSV format, external stage, source preview, and source row count.

The SQL files are templates. Do not run them with unresolved `{{...}}` placeholders. Snowflake SQL does not automatically load `.env` files.

## Private configuration

Copy `.env.example` to `.env` in a local clone. Fill in `AZURE_TENANT_ID` and `AZURE_STORAGE_URL`. No Azure client secret, SAS token, or account key is needed for this storage-integration approach. Keep the populated `.env` outside the public Snowflake Git workspace. `.gitignore` excludes `.env` files and rendered SQL; `.env.example` is safe to commit.

Run locally with Python 3:

```powershell
python render_sql.py
```

The renderer only writes the two configured SQL files into `.rendered/`; it does not connect to Snowflake or execute anything. Open those rendered files in a private Snowflake workspace and run file 01, then file 02. An alternative is to copy each template into a private worksheet and replace its placeholders manually using your private configuration.

For a new integration, inspect `DESC STORAGE INTEGRATION` and complete the Azure consent/service-principal container permissions before testing the stage. Do not commit tenant-specific output, consent URLs, source employee records, or query results.

`IF NOT EXISTS` preserves existing objects. It does not update an existing integration, stage, or file format when configuration changes. Inspect the objects and deliberately alter their settings when needed. The validation queries require a warehouse and may consume credits.

The Silver/Gold comments retain the original project's intended SCD organization. Neither SCD Type 1 nor Type 2 is implemented by these setup scripts.

References: [Azure storage configuration](https://docs.snowflake.com/en/user-guide/data-load-azure-config), [storage integration syntax](https://docs.snowflake.com/en/sql-reference/sql/create-storage-integration).
