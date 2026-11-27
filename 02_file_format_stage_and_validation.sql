-- 02: CSV file format, external stage, and source validation
-- Source: LearningWorkspace/PracticeSCD.sql
-- Template: render locally with `python render_sql.py` before running in Snowflake.
-- Prerequisite: 01_database_and_storage_integration.sql and Azure authorization.

USE DATABASE EMPLOYEE_DB;
USE SCHEMA BRONZE;

-- Preserve the source file's CSV parsing rules.
CREATE FILE FORMAT IF NOT EXISTS HR_CSV_FORMAT
    TYPE = CSV
    SKIP_HEADER = 1
    FIELD_DELIMITER = ','
    RECORD_DELIMITER = '\n'
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'
    DATE_FORMAT = 'YYYY-MM-DD'
    EMPTY_FIELD_AS_NULL = TRUE
    ERROR_ON_COLUMN_COUNT_MISMATCH = TRUE;

SHOW FILE FORMATS IN SCHEMA EMPLOYEE_DB.BRONZE;

CREATE STAGE IF NOT EXISTS HR_EXTERNAL_STAGE
    URL = '{{AZURE_STORAGE_URL}}'
    STORAGE_INTEGRATION = HR_AZURE_INTEGRATION
    FILE_FORMAT = HR_CSV_FORMAT;

-- Confirm existing objects match the intended settings on reruns.
DESC FILE FORMAT HR_CSV_FORMAT;
DESC STAGE HR_EXTERNAL_STAGE;

-- Validation only: these statements do not ingest records into a table.
-- Stage queries require a selected warehouse and may consume compute credits.
LIST @HR_EXTERNAL_STAGE;

SELECT
    $1 AS Employee_ID,
    $2 AS First_Name,
    $3 AS Last_Name,
    $4 AS Department,
    $5 AS Job_Title,
    $6 AS City,
    $7 AS Annual_Salary,
    $8 AS Hire_Date,
    $9 AS Employment_Status,
    $10 AS Effective_Date,
    METADATA$FILENAME AS Source_File
FROM @HR_EXTERNAL_STAGE
LIMIT 10;

SELECT COUNT(*) AS Source_Row_Count
FROM @HR_EXTERNAL_STAGE;
