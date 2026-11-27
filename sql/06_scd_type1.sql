-- ============================================================================
-- 06 | Clean and merge current employee state
-- Purpose: Type, validate, deduplicate, and apply SCD Type 1 upserts.
-- Prerequisites: File 04 stream exists; file 05 has loaded the current batch.
-- Execution: Run per batch, followed by file 07 processing before the next batch.
-- See docs/SETUP.md for batch order and docs/IMPLEMENTATION_REVIEW.md for limits.
-- ============================================================================

USE DATABASE EMPLOYEE_DB;

USE WAREHOUSE COMPUTE_WH;
USE SCHEMA SILVER;

-- 1. Invalid rows remain in Bronze; this view filters them out of Silver.
-- 2. Deduplicate by business key using effective date, load time, then filename.
-- Exact ties within one file are not resolved by an additional source row ID.
CREATE OR REPLACE VIEW SILVER.VW_EMPLOYEE_CLEAN AS

WITH CLEANED AS (
    SELECT
        TRY_TO_NUMBER(EMPLOYEE_ID) AS EMPLOYEE_ID,
        TRIM(FIRST_NAME) AS FIRST_NAME,
        TRIM(LAST_NAME) AS LAST_NAME,
        TRIM(DEPARTMENT) AS DEPARTMENT,
        TRIM(JOB_TITLE) AS JOB_TITLE,
        TRIM(CITY) AS CITY,

        TRY_TO_DECIMAL(
            ANNUAL_SALARY, 12, 2
        ) AS ANNUAL_SALARY,

        TRY_TO_DATE(
            HIRE_DATE, 'YYYY-MM-DD'
        ) AS HIRE_DATE,

        UPPER(TRIM(EMPLOYMENT_STATUS))
            AS EMPLOYMENT_STATUS,

        TRY_TO_DATE(
            EFFECTIVE_DATE, 'YYYY-MM-DD'
        ) AS EFFECTIVE_DATE,

        SOURCE_FILE,
        LOAD_TIMESTAMP

    FROM BRONZE.EMPLOYEE_STG
)

SELECT *
FROM CLEANED

WHERE EMPLOYEE_ID IS NOT NULL
    AND ANNUAL_SALARY IS NOT NULL
    AND ANNUAL_SALARY >= 0
    AND HIRE_DATE IS NOT NULL
    AND EFFECTIVE_DATE IS NOT NULL
    AND EFFECTIVE_DATE >= HIRE_DATE
    AND EMPLOYMENT_STATUS IN ('ACTIVE', 'TERMINATED')

QUALIFY ROW_NUMBER() OVER (
    PARTITION BY EMPLOYEE_ID
    ORDER BY EFFECTIVE_DATE DESC,
             LOAD_TIMESTAMP DESC,
             SOURCE_FILE DESC
) = 1;

-- 3. Overwrite only a newer/equal-effective business change; unchanged snapshot
-- rows do not change timestamps or produce unnecessary stream update pairs.
-- EFFECTIVE_DATE alone is deliberately not treated as a business change.
MERGE INTO SILVER.EMPLOYEE_SILVER T

USING SILVER.VW_EMPLOYEE_CLEAN S

ON T.EMPLOYEE_ID = S.EMPLOYEE_ID

WHEN MATCHED
    AND S.EFFECTIVE_DATE >= T.EFFECTIVE_DATE
    AND (
        T.FIRST_NAME IS DISTINCT FROM S.FIRST_NAME
        OR T.LAST_NAME IS DISTINCT FROM S.LAST_NAME
        OR T.DEPARTMENT IS DISTINCT FROM S.DEPARTMENT
        OR T.JOB_TITLE IS DISTINCT FROM S.JOB_TITLE
        OR T.CITY IS DISTINCT FROM S.CITY
        OR T.ANNUAL_SALARY IS DISTINCT FROM S.ANNUAL_SALARY
        OR T.HIRE_DATE IS DISTINCT FROM S.HIRE_DATE
        OR T.EMPLOYMENT_STATUS IS DISTINCT FROM S.EMPLOYMENT_STATUS
    )

THEN UPDATE SET
    T.FIRST_NAME = S.FIRST_NAME,
    T.LAST_NAME = S.LAST_NAME,
    T.DEPARTMENT = S.DEPARTMENT,
    T.JOB_TITLE = S.JOB_TITLE,
    T.CITY = S.CITY,
    T.ANNUAL_SALARY = S.ANNUAL_SALARY,
    T.HIRE_DATE = S.HIRE_DATE,
    T.EMPLOYMENT_STATUS = S.EMPLOYMENT_STATUS,
    T.EFFECTIVE_DATE = S.EFFECTIVE_DATE,
    T.SOURCE_FILE = S.SOURCE_FILE,
    T.UPDATED_AT = CURRENT_TIMESTAMP()

WHEN NOT MATCHED THEN

INSERT (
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
    CREATED_AT,
    UPDATED_AT
)

VALUES (
    S.EMPLOYEE_ID,
    S.FIRST_NAME,
    S.LAST_NAME,
    S.DEPARTMENT,
    S.JOB_TITLE,
    S.CITY,
    S.ANNUAL_SALARY,
    S.HIRE_DATE,
    S.EMPLOYMENT_STATUS,
    S.EFFECTIVE_DATE,
    S.SOURCE_FILE,
    CURRENT_TIMESTAMP(),
    CURRENT_TIMESTAMP()
);

-- 4. Inspect pending CDC; this SELECT does not consume the stream.
SELECT METADATA$ACTION, METADATA$ISUPDATE, COUNT(*) AS CHANGE_RECORDS
FROM SILVER.EMPLOYEE_STREAM
GROUP BY METADATA$ACTION, METADATA$ISUPDATE;
