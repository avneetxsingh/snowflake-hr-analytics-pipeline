# Snowflake HR Analytics Pipeline

**Incremental employee data. A reliable current view. A traceable employment history.**

An Azure-to-Snowflake ELT project that turns HR CSV batches into a typed employee table and an effective-dated history dimension. Built with **Azure Blob Storage, Snowflake SQL, Streams, Tasks, CDC, SCD Type 1, SCD Type 2, and Medallion Architecture**.

The business question: **who works here now, and what did the workforce and annual payroll look like on a previous date?** Silver answers current-state questions. Gold preserves promotions, salary changes, relocations, and terminations without rewriting the past.

| What was built | How it was validated |
|---|---|
| Private Azure Blob storage to Bronze via incremental `COPY INTO` | 3 synthetic CSV batches; 46 source records |
| Typed, cleaned, deduplicated Silver table with SCD Type 1 `MERGE` | 34 employees; 33 active after a termination |
| Silver standard stream to transactional Gold SCD Type 2 procedure | 43 versions: 34 current and 9 expired |
| Three dependent Snowflake tasks with a two-minute root schedule | Read-only live evidence and documented activation/monitoring |
| Historical payroll analytics | Live current payroll **$2,533,500**; November 25 payroll **$2,290,000** |

**Validation status:** eight live final-state metrics matched expectations, **14 live data-quality checks passed**, and eight local fixture tests passed. Task history shows two successful runs for each stage, alongside earlier documented Bronze failures. A fresh-account deployment and sustained scheduled operation are not claimed. [Validation evidence](docs/VALIDATION.md) · [Known limitations](docs/LIMITATIONS.md)

## Architecture

![Azure Blob to Snowflake Bronze, Silver, CDC stream, and Gold history, orchestrated by dependent tasks](docs/architecture.svg)

1. A new CSV batch arrives in the private Azure container. A storage integration authorizes the external stage.
2. `COPY INTO` loads new files into Bronze and records source filename and scan timestamp.
3. A cleaning view validates types and business rules, then selects the latest record per employee. A `MERGE` updates Silver only when tracked business attributes change.
4. A standard stream captures Silver inserts, update pairs, and deletes.
5. `GOLD.PROCESS_SCD2()` expires previous versions and inserts new ones within one transaction, advancing the stream offset only on commit.
6. The task graph runs Bronze → Silver → Gold. Gold is conditional on `SYSTEM$STREAM_HAS_DATA`.

**Processing contract:** publish one chronological batch at a time and process it completely before publishing the next. A net-change stream and a latest-record view do not preserve every intermediate event when several batches are collapsed into one run.

## Demonstrated results

All records are fictional. Salaries are annual USD amounts. Days two and three are incremental upsert batches; missing employees are not deletions.

| Batch | Source rows | New | Changed | Unchanged | Silver employees | Gold versions | Active annual payroll |
|---|---:|---:|---:|---:|---:|---:|---:|
| November 25, 2026 | 30 | 30 | 0 | 0 | 30 | 30 | $2,290,000 |
| November 26, 2026 | 8 | 2 | 5 | 1 | 32 | 37 | $2,466,500 |
| November 27, 2026 | 8 | 2 | 4 | 2 | 34 | 43 | $2,533,500 |

Employee **1001** has three versions: initial employment state, promotion/pay rise, then relocation. Employee **1007** becomes `TERMINATED` and remains a current dimension version while being excluded from active payroll. [Batch walkthrough and expected outputs](docs/EXPECTED_RESULTS.md)

## Repository guide

```text
data/                  Three synthetic CSV batches and their contract
sql/                   Nine ordered SQL scripts with prerequisites and comments
docs/                  Setup, architecture, decisions, validation, and limitations
docs/expected/         Reference outputs derived from the bundled CSVs
docs/evidence/         Observed live validation results
screenshots/           Cropped execution evidence, with provenance notes
scripts/               Local reference model for repeatable fixture checks
tests/                 Automated fixture and history-invariant tests
.github/workflows/     CI checks requiring no cloud credentials
.env.example           Placeholder configuration; populated .env stays private
render_sql.py          Local SQL template rendering; never executes SQL
LICENSE                MIT
```

| SQL | Responsibility |
|---|---|
| [01_environment_setup.sql](sql/01_environment_setup.sql) | Database, schemas, and demo warehouse |
| [02_storage_integration.sql](sql/02_storage_integration.sql) | Azure identity integration, CSV format, external stage |
| [03_create_tables.sql](sql/03_create_tables.sql) | Bronze, Silver, and Gold table contracts |
| [04_streams.sql](sql/04_streams.sql) | Standard CDC stream created before the first Silver MERGE |
| [05_data_ingestion.sql](sql/05_data_ingestion.sql) | Incremental file loading and lineage |
| [06_scd_type1.sql](sql/06_scd_type1.sql) | Cleaning, validation, deduplication, current-state MERGE |
| [07_scd_type2.sql](sql/07_scd_type2.sql) | Transactional history procedure and manual processing |
| [08_tasks.sql](sql/08_tasks.sql) | Dependent task definitions and commented operations |
| [09_data_quality_tests.sql](sql/09_data_quality_tests.sql) | Quality invariants, final metrics, employee history |

## Run it

**Local review, no cloud account needed:**

```bash
git clone https://github.com/avneetxsingh/snowflake-hr-analytics-pipeline.git
cd snowflake-hr-analytics-pipeline
python -m unittest discover -s tests -v
python scripts/reference_pipeline.py
```

The Python model checks the sample business outcomes; it is not a substitute for executing the SQL in Snowflake.

**Cloud reproduction:** copy `.env.example` to a private `.env`, configure your tenant and storage path, and run `python render_sql.py`. Follow the [Azure and Snowflake setup guide](docs/SETUP.md) for consent/RBAC, exact script order, batch-by-batch processing, and optional task activation. SQL does not automatically load `.env` files. Rendered SQL stays outside Git.

## Engineering notes

- [Design decisions](docs/DESIGN_DECISIONS.md): why Streams, Tasks, two SCD types, and transactional history.
- [Data dictionary](docs/DATA_DICTIONARY.md): keys, types, lineage, and validity semantics.
- [Implementation review](docs/IMPLEMENTATION_REVIEW.md): preserved logic, small packaging fixes, and operational risks.
- [Limitations](docs/LIMITATIONS.md): ordering, late arrivals, retention, quality gating, and cost.
- [Security review](docs/SECURITY.md): private configuration, identity-based Azure access, and publication checks.

## License

This project is available under the [MIT License](LICENSE). The included employee datasets are synthetic demonstration data.
