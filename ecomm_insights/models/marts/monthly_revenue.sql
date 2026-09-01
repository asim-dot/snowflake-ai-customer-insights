{{
  config(
    materialized = 'dynamic_table',
    target_lag = '1 hour',
    snowflake_warehouse = 'TRANSFORM_WH'
  )
}}

-- Dynamic Table instead of a plain dbt table: this mart should stay
-- fresh as new orders land, without needing a manual dbt run or a
-- hand-built Stream+Task pair (which is exactly what Snowflake is
-- doing under the hood here - see docs/adr_003_dynamic_tables.md
-- for the reasoning behind this choice vs. the other marts).

select
    date_trunc('month', order_purchase_timestamp) as order_month,
    count(distinct order_id) as total_orders,
    sum(payment_total) as total_revenue,
    round(avg(payment_total), 2) as avg_order_value
from {{ ref('int_order_facts') }}
where order_status = 'delivered'   -- exclude canceled/unavailable orders from revenue
group by 1
order by 1