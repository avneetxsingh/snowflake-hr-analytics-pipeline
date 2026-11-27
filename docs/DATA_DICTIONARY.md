# Data contracts

Each CSV has exactly ten columns and one header row. Files are incremental upsert batches after the initial snapshot. All employee records are fictional. The salary unit is annual USD.

| Source column | Silver type | Meaning |
|---|---|---|
| employee_id | INT, NOT NULL | Employee business key |
| first_name / last_name | VARCHAR(100) | Fictional employee name |
| department | VARCHAR(100) | Employee department |
| job_title | VARCHAR(100) | Role title |
| city | VARCHAR(100) | Work location |
| annual_salary | NUMBER(12,2) | Nonnegative annual compensation in USD |
| hire_date | DATE | Original hire date, ISO source text |
| employment_status | VARCHAR(20) | Trimmed/uppercased ACTIVE or TERMINATED |
| effective_date | DATE | Source business-effective date; must be on/after hire date |

Bronze stores these values as VARCHAR and adds `SOURCE_FILE` plus `LOAD_TIMESTAMP` from `METADATA$FILENAME` and `METADATA$START_SCAN_TIME`. Silver adds `CREATED_AT` and `UPDATED_AT`; unchanged business states do not update those timestamps.

Gold replaces the source effective-date field with `START_DATE`, adds `END_DATE`, `IS_CURRENT`, an autoincrement `EMPLOYEE_KEY`, and load lineage. Validity is half-open: `START_DATE <= as_of_date AND (END_DATE > as_of_date OR END_DATE IS NULL)`.

`EMPLOYEE_KEY` values are generated, so expected outputs omit exact surrogate keys and runtime timestamps. Do not expect those values to be identical across accounts or replays.
