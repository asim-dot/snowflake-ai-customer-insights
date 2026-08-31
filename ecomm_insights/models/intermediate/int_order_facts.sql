-- Intermediate: this is where joins + business logic start.
-- One row per order, with item totals and payment totals rolled up.

with items as (
    select
        order_id,
        count(*) as item_count,
        sum(price) as items_price_total,
        sum(freight_value) as freight_total
    from {{ ref('stg_order_items') }}
    group by order_id
),

payments as (
    select
        order_id,
        sum(payment_value) as payment_total,
        max(payment_installments) as max_installments
    from {{ ref('stg_order_payments') }}
    group by order_id
)

select
    o.order_id,
    o.customer_id,
    o.order_status,
    o.order_purchase_timestamp,
    o.days_to_deliver,
    o.was_late,
    i.item_count,
    i.items_price_total,
    i.freight_total,
    p.payment_total,
    p.max_installments
from {{ ref('stg_orders') }} o
left join items i on o.order_id = i.order_id
left join payments p on o.order_id = p.order_id
