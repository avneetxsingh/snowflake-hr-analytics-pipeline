-- ============================================================================
-- 04 | Capture Silver changes
-- Purpose: Track inserts, update pairs, and deletes for Gold history processing.
-- Prerequisites: File 03; create this stream BEFORE the first Silver MERGE.
-- Execution: Run once. Do not replace an existing stream or reset its offset.
-- See docs/SETUP.md for batch order and docs/IMPLEMENTATION_REVIEW.md for limits.
-- ============================================================================

USE DATABASE EMPLOYEE_DB;

USE SCHEMA SILVER;

-- A standard stream records net changes since its last consumed offset.
CREATE STREAM IF NOT EXISTS EMPLOYEE_STREAM
    ON TABLE EMPLOYEE_SILVER
    APPEND_ONLY = FALSE;

SHOW STREAMS IN SCHEMA EMPLOYEE_DB.SILVER;

-- SELECT is inspection only; DML against the stream advances it on commit.
SELECT METADATA$ACTION, METADATA$ISUPDATE, COUNT(*) AS CHANGE_RECORDS
FROM SILVER.EMPLOYEE_STREAM
GROUP BY METADATA$ACTION, METADATA$ISUPDATE;
