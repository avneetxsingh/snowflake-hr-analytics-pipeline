-- ============================================================================
-- 05 | Incremental file ingestion
-- Purpose: Load newly arrived CSV files into Bronze with source lineage.
-- Prerequisites: Files 02-04; upload ONE batch and finish its Silver/Gold processing.
-- Execution: Run once per batch. Never use FORCE=TRUE for normal replay.
-- See docs/SETUP.md for batch order and docs/IMPLEMENTATION_REVIEW.md for limits.
-- ============================================================================

USE DATABASE EMPLOYEE_DB;

USE WAREHOUSE COMPUTE_WH;

-- Publish files in chronological order. Loading all three before a Silver MERGE
-- would collapse intermediate states because the cleaning view selects latest.
-- COPY load metadata prevents already loaded files from being loaded again
-- within its documented retention window; it is not permanent deduplication.
LIST @BRONZE.HR_EXTERNAL_STAGE;

COPY INTO BRONZE.EMPLOYEE_STG (
    EMPLOYEE_ID,
    FIRST_NAME,
    LAST_NAME,
    DEPARTMENT,
    JOB_TITLE,
    CITY,
    ANNUAL_SALARY,
    HIRE_DATE,
    EMPLOYMENT_STATUS,
    EFFECTIVE_DATE,
    SOURCE_FILE,
    LOAD_TIMESTAMP
)
FROM (
    SELECT
        $1,
        $2,
        $3,
        $4,
        $5,
        $6,
        $7,
        $8,
        $9,
        $10,
        METADATA$FILENAME,
        METADATA$START_SCAN_TIME
    FROM @BRONZE.HR_EXTERNAL_STAGE
)
ON_ERROR = ABORT_STATEMENT;

-- Inspect lineage and row counts without changing data.
SELECT SOURCE_FILE, COUNT(*) AS SOURCE_ROWS
FROM BRONZE.EMPLOYEE_STG
GROUP BY SOURCE_FILE
ORDER BY SOURCE_FILE;
