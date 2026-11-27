-- ============================================================================
-- 07 | Transactional employee history
-- Purpose: Apply Silver CDC to the Gold SCD Type 2 dimension.
-- Prerequisites: File 04 stream and file 03 Gold table; configure this before tasks.
-- Execution: Create procedure once. CALL once after each manual Silver batch.
-- See docs/SETUP.md for batch order and docs/IMPLEMENTATION_REVIEW.md for limits.
-- ============================================================================

USE DATABASE EMPLOYEE_DB;
USE WAREHOUSE COMPUTE_WH;

USE SCHEMA GOLD;

-- All stream-consuming statements share one explicit transaction. Gold updates
-- and offset advancement commit together; a failure rolls back both.
-- Validity is [START_DATE, END_DATE), with NULL marking the open interval.
-- Updates use INSERT/update-pair records; standalone DELETE records close rows.
-- Supported demo: process every batch before the next Silver MERGE.
CREATE OR REPLACE PROCEDURE GOLD.PROCESS_SCD2()
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
BEGIN

    BEGIN TRANSACTION;

    -- STEP 1: Expire old versions of updated employees

    UPDATE GOLD.DIM_EMPLOYEE T
    SET
        END_DATE = S.EFFECTIVE_DATE,
        IS_CURRENT = FALSE

    FROM SILVER.EMPLOYEE_STREAM S

    WHERE T.EMPLOYEE_ID = S.EMPLOYEE_ID
        AND T.IS_CURRENT = TRUE
        AND S.METADATA$ACTION = 'INSERT'
        AND S.METADATA$ISUPDATE = TRUE;

    -- STEP 2: Expire physically deleted employees

    UPDATE GOLD.DIM_EMPLOYEE T
    SET
        END_DATE = CURRENT_DATE(),
        IS_CURRENT = FALSE

    FROM SILVER.EMPLOYEE_STREAM S

    WHERE T.EMPLOYEE_ID = S.EMPLOYEE_ID
        AND T.IS_CURRENT = TRUE
        AND S.METADATA$ACTION = 'DELETE'
        AND S.METADATA$ISUPDATE = FALSE;

    -- STEP 3: Insert new employees and updated versions

    INSERT INTO GOLD.DIM_EMPLOYEE (
        EMPLOYEE_ID,
        FIRST_NAME,
        LAST_NAME,
        DEPARTMENT,
        JOB_TITLE,
        CITY,
        ANNUAL_SALARY,
        HIRE_DATE,
        EMPLOYMENT_STATUS,
        START_DATE,
        END_DATE,
        IS_CURRENT,
        SOURCE_FILE,
        LOAD_TIMESTAMP
    )

    SELECT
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
        NULL,
        TRUE,
        SOURCE_FILE,
        CURRENT_TIMESTAMP()

    FROM SILVER.EMPLOYEE_STREAM

    WHERE METADATA$ACTION = 'INSERT';

    -- STEP 4: Commit changes and advance stream offset

    COMMIT;

    RETURN 'SCD Type 2 processed successfully';

-- STEP 5: Handle failures

EXCEPTION
    WHEN OTHER THEN
        ROLLBACK;
        RAISE;

END;
$$;

-- Manual batch processing (run after file 06; consumes the stream on commit).
CALL GOLD.PROCESS_SCD2();

SELECT IS_CURRENT, COUNT(*) AS VERSION_COUNT
FROM GOLD.DIM_EMPLOYEE
GROUP BY IS_CURRENT;

SELECT COUNT(*) AS PENDING_CHANGE_RECORDS FROM SILVER.EMPLOYEE_STREAM;
