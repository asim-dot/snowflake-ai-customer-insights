-- Mart: gold layer. Shaped around a business question ("who are our
-- customers and how valuable are they"), not around a source table.
-- This is what the Streamlit app and any dashboard queries directly.

select
    customer_id,
    customer_unique_id,
    customer_city,
    customer_state,
    total_orders,
    coalesce(lifetime_value, 0) as lifetime_value,
    round(avg_delivery_days, 1) as avg_delivery_days,
    late_delivery_count,
    first_order_date,
    last_order_date,
    case
        when total_orders >= 3 then 'repeat'
        when total_orders = 1 then 'one_time'
        else 'no_orders'
    end as customer_segment
from {{ ref('int_customer_orders') }}
