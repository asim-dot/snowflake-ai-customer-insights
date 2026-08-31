select
    date_trunc('month', order_purchase_timestamp) as order_month,
    count(distinct order_id) as total_orders,
    sum(payment_total) as total_revenue,
    round(avg(payment_total), 2) as avg_order_value
from {{ ref('int_order_facts') }}
where order_status = 'delivered'   -- exclude canceled/unavailable orders from revenue
group by 1
order by 1
