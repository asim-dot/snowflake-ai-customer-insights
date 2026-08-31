-- Intermediate: one row per customer, aggregated from order_facts.
-- This feeds the customer_summary mart directly.

select
    c.customer_id,
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,
    count(distinct f.order_id) as total_orders,
    sum(f.payment_total) as lifetime_value,
    avg(f.days_to_deliver) as avg_delivery_days,
    sum(case when f.was_late then 1 else 0 end) as late_delivery_count,
    min(f.order_purchase_timestamp) as first_order_date,
    max(f.order_purchase_timestamp) as last_order_date
from {{ ref('stg_customers') }} c
left join {{ ref('int_order_facts') }} f on c.customer_id = f.customer_id
group by 1, 2, 3, 4
