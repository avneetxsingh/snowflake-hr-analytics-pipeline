# Reproduce the pipeline

## Prerequisites

- A Snowflake account and a role with privileges to create the demonstration database, schemas, warehouse, tables, views, stream, SQL procedure, and tasks. Creating the account-level storage integration requires `CREATE INTEGRATION` (or a suitable administrator).
- An Azure subscription, a storage account, and a private Blob container/path. An Azure administrator may be needed for tenant consent and role assignments.
- Python 3.10+ for local template rendering and fixture tests. No third-party Python package is required for those scripts.

The SQL defaults to `EMPLOYEE_DB`, `COMPUTE_WH`, and the `BRONZE`, `SILVER`, `GOLD`, and `ORCHESTRATION` schemas. Choose an isolated demonstration environment. Do not drop an existing database or replace an existing stream to follow this guide.

## 1. Configure private Azure storage

Create a Blob container with anonymous/public access disabled. Reserve an `employees/` path and upload the three files there **one at a time** during the demonstration. Do not upload all batches before the first Silver/Gold processing step.

Copy `.env.example` to `.env` locally and set:

```dotenv
AZURE_TENANT_ID=your-entra-tenant-uuid
AZURE_STORAGE_URL=azure://your-account.blob.core.windows.net/your-container/employees/
```

No SAS token, storage account key, or client secret belongs in these SQL files. The tenant ID identifies the directory; it does not authenticate by itself. The template renderer validates the UUID and standard Azure Blob URL, then writes configured SQL under `.rendered/sql/`:

```bash
python render_sql.py
```

Snowflake SQL does not read `.env` automatically. Keep the populated `.env` and rendered files in a private local/private Snowflake workspace. The public Git workspace contains placeholder templates.

## 2. Bootstrap Snowflake

Run the rendered `01_environment_setup.sql`. A newly created demo warehouse is X-Small with a 60-second auto-suspend; `IF NOT EXISTS` leaves an existing warehouse's configuration unchanged.

Run section 1 of `02_storage_integration.sql`, then `DESC STORAGE INTEGRATION HR_AZURE_INTEGRATION`. Use its `AZURE_CONSENT_URL` and generated Azure application identity to complete the documented consent/RBAC flow. Grant the generated Snowflake identity `Storage Blob Data Reader` at the narrowest suitable container scope. The SQL cannot perform this Azure authorization step.

Then run the file-format/stage sections and validate with `LIST @BRONZE.HR_EXTERNAL_STAGE`. Stage reads require a usable warehouse and the Azure identity permissions. Do not publish the consent URL or the full integration description output.

Run `03_create_tables.sql`, then **04_streams.sql before the first Silver MERGE**. Creating the stream after initial Silver loading would miss that initial population for Gold.

`IF NOT EXISTS` preserves objects; it does not migrate schemas or update an old integration's tenant/path. Inspect existing definitions before deliberate ALTER statements. `CREATE OR REPLACE VIEW/PROCEDURE` updates definitions but does not rebuild existing data.

## 3. Demonstrate the batches manually

Keep scheduled tasks suspended while manually processing data. In each iteration:

1. Upload exactly the next CSV to the Azure `employees/` path.
2. Run `05_data_ingestion.sql` to load newly arrived files into Bronze.
3. Run `06_scd_type1.sql` to create/update the cleaning view and MERGE the latest employee states into Silver.
4. Run `07_scd_type2.sql` to create/update the procedure and CALL it. The call consumes CDC only after the transaction commits.
5. Run section A of `09_data_quality_tests.sql`. Inspect counts and representative employee history before publishing the next batch.

Use `employees_20261125.csv`, then `employees_20261126.csv`, then `employees_20261127.csv`. After the final batch, run section B of file 09 to compare the eight expected metrics. [Expected results](EXPECTED_RESULTS.md) describes each checkpoint.

Do not use `FORCE=TRUE` for normal replay. COPY's load metadata is time-limited and not a permanent exactly-once guarantee. Keep source filenames immutable; explicit business-key/history checks are still needed.

## 4. Deploy and operate the task graph

File `08_tasks.sql` defines a two-minute root task and two children. It deliberately leaves all operational activation commands commented. Definition deployment is separate from enabling recurring warehouse usage. All task owners and runtime roles need the required warehouse, object, and task privileges; the procedure executes as its owner. Use a dedicated least-privilege owner role for a production deployment.

For one test graph run, enable the children and execute the suspended root:

```sql
ALTER TASK EMPLOYEE_DB.ORCHESTRATION.TASK_PROCESS_GOLD RESUME;
ALTER TASK EMPLOYEE_DB.ORCHESTRATION.TASK_PROCESS_SILVER RESUME;
EXECUTE TASK EMPLOYEE_DB.ORCHESTRATION.TASK_LOAD_BRONZE;
```

`EXECUTE TASK` schedules the graph asynchronously; wait for the complete graph in task history before checking Gold. A suspended child is skipped. To enable continuous operation after successful testing:

```sql
ALTER TASK EMPLOYEE_DB.ORCHESTRATION.TASK_LOAD_BRONZE RESUME;
```

To stop future scheduled runs after the demo:

```sql
ALTER TASK EMPLOYEE_DB.ORCHESTRATION.TASK_LOAD_BRONZE SUSPEND;
```

An in-flight graph can finish after suspension. Use the monitoring SELECT in file 08 and query the stream count after Gold commits. Never run manual Gold consumers concurrently with the task graph.

## 5. Troubleshooting

| Symptom | Check |
|---|---|
| Stage access denied | Tenant consent, generated identity RBAC, allowed locations, and exact container/path |
| CSV parse failure | Ten columns, header row, comma delimiter, optional quote enclosure, ISO dates |
| Silver empty or missing records | TRY conversions, salary/date/status filters, invalid raw rows retained in Bronze |
| Gold misses initial rows | Stream existed before the first Silver MERGE |
| History collapses into latest version | Batches were loaded/merged before consuming each intermediate CDC offset |
| Tasks do not run | Children resumed, root scheduled/resumed, warehouse/task privileges, task history errors |
| Re-running setup says an object exists | Task definitions are deployment-once; inspect/suspend the graph before altering it |

## Official references

- [Configure Azure loading](https://docs.snowflake.com/en/user-guide/data-load-azure-config)
- [COPY INTO and load metadata](https://docs.snowflake.com/en/sql-reference/sql/copy-into-table)
- [Streams and transactional offsets](https://docs.snowflake.com/en/user-guide/streams-intro)
- [Task graphs](https://docs.snowflake.com/en/user-guide/tasks-graphs)
- [Manually execute a task](https://docs.snowflake.com/en/sql-reference/sql/execute-task)
