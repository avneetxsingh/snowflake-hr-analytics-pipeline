-- 01: Database, schemas, and Azure storage integration
-- Source: LearningWorkspace/PracticeSCD.sql
-- Template: render locally with `python render_sql.py` before running in Snowflake.
-- Run before 02_file_format_stage_and_validation.sql. This file does not load data.

CREATE DATABASE IF NOT EXISTS EMPLOYEE_DB;
USE DATABASE EMPLOYEE_DB;

CREATE SCHEMA IF NOT EXISTS BRONZE;
CREATE SCHEMA IF NOT EXISTS SILVER; -- Planned SCD Type 1 layer.
CREATE SCHEMA IF NOT EXISTS GOLD;   -- Planned SCD Type 2 layer.

SHOW SCHEMAS IN DATABASE EMPLOYEE_DB;

-- Requires CREATE INTEGRATION privilege (or an appropriate administrative role).
-- IF NOT EXISTS preserves any existing integration and its Azure authorization.
-- Review an existing integration's configuration rather than replacing it blindly.
CREATE STORAGE INTEGRATION IF NOT EXISTS HR_AZURE_INTEGRATION
    TYPE = EXTERNAL_STAGE
    STORAGE_PROVIDER = AZURE
    ENABLED = TRUE
    AZURE_TENANT_ID = '{{AZURE_TENANT_ID}}'
    STORAGE_ALLOWED_LOCATIONS = (
        '{{AZURE_STORAGE_URL}}'
    );

DESC STORAGE INTEGRATION HR_AZURE_INTEGRATION;

-- For a new integration, complete Azure consent and grant the Snowflake service
-- principal access to the container before running the second file's validation.
