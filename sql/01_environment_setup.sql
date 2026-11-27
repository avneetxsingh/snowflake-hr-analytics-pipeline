-- ============================================================================
-- 01 | Environment setup
-- Purpose: Establish the HR database and Medallion layers.
-- Prerequisites: A role allowed to create a database and use COMPUTE_WH.
-- Execution: Run once. Existing objects are preserved by IF NOT EXISTS.
-- ============================================================================

-- Small, auto-suspending demo warehouse. An existing warehouse is not resized.
CREATE WAREHOUSE IF NOT EXISTS COMPUTE_WH
    WAREHOUSE_SIZE = 'XSMALL'
    AUTO_SUSPEND = 60
    AUTO_RESUME = TRUE
    INITIALLY_SUSPENDED = TRUE;

CREATE DATABASE IF NOT EXISTS EMPLOYEE_DB;
USE DATABASE EMPLOYEE_DB;

-- Bronze preserves source values and ingestion metadata for traceability.
CREATE SCHEMA IF NOT EXISTS BRONZE;
-- Silver stores one cleaned, typed latest business state per employee (SCD 1).
CREATE SCHEMA IF NOT EXISTS SILVER;
-- Gold retains effective-dated employee versions (SCD 2).
CREATE SCHEMA IF NOT EXISTS GOLD;
-- Task definitions are isolated from data schemas.
CREATE SCHEMA IF NOT EXISTS ORCHESTRATION;

SHOW SCHEMAS IN DATABASE EMPLOYEE_DB;
