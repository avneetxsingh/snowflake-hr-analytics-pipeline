-- ============================================================================
-- 03 | Bronze, Silver, and Gold tables
-- Purpose: Create the raw, current-state, and historical employee contracts.
-- Prerequisites: File 01.
-- Execution: Run once. IF NOT EXISTS does not migrate existing table schemas.
-- See docs/SETUP.md for batch order and docs/IMPLEMENTATION_REVIEW.md for limits.
-- ============================================================================

USE DATABASE EMPLOYEE_DB;

-- 1. Raw landing table: keep malformed values available for inspection.
CREATE TABLE IF NOT EXISTS BRONZE.EMPLOYEE_STG (
    EMPLOYEE_ID VARCHAR,
    FIRST_NAME VARCHAR,
    LAST_NAME VARCHAR,
    DEPARTMENT VARCHAR,
    JOB_TITLE VARCHAR,
    CITY VARCHAR,
    ANNUAL_SALARY VARCHAR,
    HIRE_DATE VARCHAR,
    EMPLOYMENT_STATUS VARCHAR,
    EFFECTIVE_DATE VARCHAR,
    SOURCE_FILE VARCHAR,
    LOAD_TIMESTAMP TIMESTAMP_LTZ
);

-- 2. Current state: one row per employee business key after the MERGE.
-- Primary keys on standard Snowflake tables are informational; test uniqueness.
CREATE TABLE IF NOT EXISTS SILVER.EMPLOYEE_SILVER (
    EMPLOYEE_ID INT NOT NULL,
    FIRST_NAME VARCHAR(100),
    LAST_NAME VARCHAR(100),
    DEPARTMENT VARCHAR(100),
    JOB_TITLE VARCHAR(100),
    CITY VARCHAR(100),
    ANNUAL_SALARY NUMBER(12,2),
    HIRE_DATE DATE,
    EMPLOYMENT_STATUS VARCHAR(20),
    EFFECTIVE_DATE DATE,
    SOURCE_FILE VARCHAR,
    CREATED_AT TIMESTAMP_LTZ,
    UPDATED_AT TIMESTAMP_LTZ,

    CONSTRAINT PK_EMPLOYEE
        PRIMARY KEY (EMPLOYEE_ID)
);

-- 3. Historical dimension: surrogate key plus half-open validity interval.
-- A current version has END_DATE IS NULL and IS_CURRENT = TRUE.
CREATE TABLE IF NOT EXISTS GOLD.DIM_EMPLOYEE (
    EMPLOYEE_KEY NUMBER AUTOINCREMENT,
    EMPLOYEE_ID INT NOT NULL,
    FIRST_NAME VARCHAR(100),
    LAST_NAME VARCHAR(100),
    DEPARTMENT VARCHAR(100),
    JOB_TITLE VARCHAR(100),
    CITY VARCHAR(100),
    ANNUAL_SALARY NUMBER(12,2),
    HIRE_DATE DATE,
    EMPLOYMENT_STATUS VARCHAR(20),

    START_DATE DATE NOT NULL,
    END_DATE DATE,
    IS_CURRENT BOOLEAN DEFAULT TRUE,

    SOURCE_FILE VARCHAR,
    LOAD_TIMESTAMP TIMESTAMP_LTZ
        DEFAULT CURRENT_TIMESTAMP(),

    CONSTRAINT PK_DIM_EMPLOYEE
        PRIMARY KEY (EMPLOYEE_KEY)
);
