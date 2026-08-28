-- ============================================================
-- Phase 1.3 — Streams + Tasks: simulate incremental arrival
--
-- Olist is a static historical dump, so to genuinely demonstrate
-- incremental processing (not just claim it), split the orders CSV
-- locally into 2-3 batches by date BEFORE loading, and load them one
-- at a time over a few days/hours instead of all at once. The Stream
-- below then has real new rows to pick up each time, and the Task
-- proves out your scheduling logic. Note this technique explicitly
-- in your README - it shows you understand the difference between
-- "code that would work incrementally" and "code you've actually
-- run incrementally."
-- ============================================================

USE ROLE SYSADMIN;
USE DATABASE ECOMM_RAW;
USE SCHEMA LANDING;


CREATE OR REPLACE STREAM orders_stream ON TABLE orders
  APPEND_ONLY = TRUE
  COMMENT = 'Change tracking for incremental orders processing';

SELECT * FROM orders_stream LIMIT 10;

-- ---- A landing table for "processed" orders, populated only from new stream rows ----
CREATE TABLE IF NOT EXISTS ECOMM_STAGING.STAGING.orders_incremental_log (
    order_id        VARCHAR,
    loaded_at       TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    metadata_action VARCHAR
);

-- (In Phase 2 this Task will be replaced/extended by dbt incremental models -
--  this simple version exists to prove the mechanics work end-to-end first.)
CREATE OR REPLACE TASK process_new_orders
  WAREHOUSE = TRANSFORM_WH
  SCHEDULE = 'USING CRON 0 * * * * UTC'
AS
  INSERT INTO ECOMM_STAGING.STAGING.orders_incremental_log (order_id, metadata_action)
  SELECT order_id, METADATA$ACTION
  FROM orders_stream;

ALTER TASK process_new_orders RESUME;

-- EXECUTE TASK process_new_orders;

-- Check task run history
SELECT *
FROM TABLE(INFORMATION_SCHEMA.TASK_HISTORY())
ORDER BY scheduled_time DESC
LIMIT 10;
