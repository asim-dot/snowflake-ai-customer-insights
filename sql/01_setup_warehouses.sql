SELECT CURRENT_ACCOUNT(),
       CURRENT_REGION(),
       CURRENT_VERSION();

USE ROLE ACCOUNTADMIN;

CREATE OR REPLACE RESOURCE MONITOR SNOWFLAKE_AI_CUSTOMER_INSIGHTS_GUARDRAIL
    WITH CREDIT_QUOTA = 320
    FREQUENCY = NEVER
    START_TIMESTAMP = IMMEDIATELY
    TRIGGERS
        ON 90 PERCENT DO NOTIFY
        ON 100 PERCENT DO SUSPEND;

ALTER ACCOUNT SET RESOURCE_MONITOR =
    SNOWFLAKE_AI_CUSTOMER_INSIGHTS_GUARDRAIL;

SHOW RESOURCE MONITORS;
----------------------------------------------------

-- ============================================================
-- Phase 1.0 — Foundation: databases, schemas, warehouses
-- (Resource monitor already set at ACCOUNT level as
--  SNOWFLAKE_AI_CUSTOMER_INSIGHTS_GUARDRAIL - no need to duplicate
--  it here, it covers every warehouse automatically.)
-- ============================================================

USE ROLE SYSADMIN;

-- ---- Warehouses, right-sized on purpose (state this reasoning in your README) ----
CREATE WAREHOUSE IF NOT EXISTS LOAD_WH
  WAREHOUSE_SIZE = 'XSMALL'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE
  COMMENT = 'Used for raw file loads / COPY INTO / Snowpipe';

CREATE WAREHOUSE IF NOT EXISTS TRANSFORM_WH
  WAREHOUSE_SIZE = 'SMALL'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE
  COMMENT = 'Used for dbt runs and Dynamic Table refreshes';

CREATE WAREHOUSE IF NOT EXISTS AI_WH
  WAREHOUSE_SIZE = 'XSMALL'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE
  COMMENT = 'Used for Cortex AI functions - kept small per Snowflake cost guidance';

CREATE WAREHOUSE IF NOT EXISTS APP_WH
  WAREHOUSE_SIZE = 'XSMALL'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE
  COMMENT = 'Used by the Streamlit-in-Snowflake app';

-- ---- Databases & schemas (medallion layout) ----
CREATE DATABASE IF NOT EXISTS ECOMM_RAW;
CREATE DATABASE IF NOT EXISTS ECOMM_STAGING;
CREATE DATABASE IF NOT EXISTS ECOMM_ANALYTICS;

USE DATABASE ECOMM_RAW;
CREATE SCHEMA IF NOT EXISTS LANDING;      -- raw, untouched tables

USE DATABASE ECOMM_STAGING;
CREATE SCHEMA IF NOT EXISTS STAGING;      -- dbt staging models land here

USE DATABASE ECOMM_ANALYTICS;
CREATE SCHEMA IF NOT EXISTS MARTS;        -- dbt marts (gold layer)
CREATE SCHEMA IF NOT EXISTS AI_ENRICHED;  -- Cortex outputs (Phase 4)

-- ---- Query tagging convention (mention this in README as cost-attribution practice) ----

-- ALTER WAREHOUSE LOAD_WH SET QUERY_TAG = 'phase1_ingestion';
-- ALTER WAREHOUSE TRANSFORM_WH SET QUERY_TAG = 'dbt_transform';
-- ALTER WAREHOUSE AI_WH SET QUERY_TAG = 'cortex_ai';
-- ALTER WAREHOUSE APP_WH SET QUERY_TAG = 'streamlit_app';


-- ---- Sanity check ----
SHOW WAREHOUSES;
SHOW DATABASES LIKE 'ECOMM%';
-- CI test