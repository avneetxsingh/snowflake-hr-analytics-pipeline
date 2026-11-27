-- ============================================================================
-- 02 | Azure storage integration
-- Purpose: Connect private Azure Blob storage to an external Snowflake stage.
-- Prerequisites: File 01; CREATE INTEGRATION privilege; Azure consent/RBAC.
-- Execution: Render placeholders locally first. Review existing objects on reruns.
-- See docs/SETUP.md for batch order and docs/IMPLEMENTATION_REVIEW.md for limits.
-- ============================================================================

USE DATABASE EMPLOYEE_DB;
USE WAREHOUSE COMPUTE_WH;

USE SCHEMA BRONZE;

-- 1. Account-level identity: no SAS token or account key is embedded.
CREATE STORAGE INTEGRATION IF NOT EXISTS HR_AZURE_INTEGRATION
    TYPE = EXTERNAL_STAGE
    STORAGE_PROVIDER = AZURE
    ENABLED = TRUE
    AZURE_TENANT_ID = '{{AZURE_TENANT_ID}}'
    STORAGE_ALLOWED_LOCATIONS = (
        '{{AZURE_STORAGE_URL}}'
    );

-- 2. New deployments: complete Azure consent/RBAC using this output before
--    running LIST or SELECT against the stage. Do not publish consent URLs.
DESC STORAGE INTEGRATION HR_AZURE_INTEGRATION;

-- 3. Parse ten CSV columns; source date strings use ISO YYYY-MM-DD.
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

-- 4. Bind the approved container/path to the integration and file format.
CREATE STAGE IF NOT EXISTS HR_EXTERNAL_STAGE
    URL = '{{AZURE_STORAGE_URL}}'
    STORAGE_INTEGRATION = HR_AZURE_INTEGRATION
    FILE_FORMAT = HR_CSV_FORMAT;

-- 5. Read-only connectivity checks; require a warehouse and Azure authorization.
LIST @BRONZE.HR_EXTERNAL_STAGE;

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

SELECT COUNT(*)
FROM @HR_EXTERNAL_STAGE;

ALTER STAGE EMPLOYEE_DB.BRONZE.HR_EXTERNAL_STAGE
SET FILE_FORMAT = (
    FORMAT_NAME = 'EMPLOYEE_DB.BRONZE.HR_CSV_FORMAT'
);
