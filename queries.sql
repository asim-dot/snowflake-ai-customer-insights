SELECT * FROM ECOMM_STAGING.STAGING.stg_customers LIMIT 10;

SELECT * FROM ECOMM_ANALYTICS.MARTS.customer_summary LIMIT 10;

SHOW DYNAMIC TABLES IN SCHEMA ECOMM_ANALYTICS.MARTS;
SELECT * FROM ECOMM_ANALYTICS.MARTS.monthly_revenue LIMIT 10;


-- ============================================================
-- Check Cortex availability before starting Phase 4
-- ============================================================

-- 1. Quick functional test: if this runs and returns a sentiment
--    score, Cortex LLM functions are enabled and working.
SELECT SNOWFLAKE.CORTEX.SENTIMENT('This product is amazing, I love it!') AS test_sentiment;

-- 2. Test the newer AI_* namespace too, since Snowflake has been
--    migrating toward this naming - one or both should work.
SELECT AI_SENTIMENT('This product is amazing, I love it!') AS test_sentiment_v2;

-- 3. Test COMPLETE (the general-purpose LLM function you'll use
--    for classification and translation later in Phase 4).
SELECT SNOWFLAKE.CORTEX.COMPLETE('llama3.1-8b', 'Say hello in one word.') AS test_complete;

-- 4. Check your account's region - Cortex features are region-gated,
--    so this tells us if anything is missing due to region rather
--    than account settings.
SELECT CURRENT_REGION(), CURRENT_ACCOUNT();

ALTER ACCOUNT SET CORTEX_ENABLED_CROSS_REGION = 'ANY_REGION';