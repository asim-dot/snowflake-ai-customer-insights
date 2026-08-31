select
    order_id,
    customer_id,
    order_status,
    order_purchase_timestamp,
    order_approved_at,
    order_delivered_carrier_date,
    order_delivered_customer_date,
    order_estimated_delivery_date,
    -- a couple of light derived columns are fine at staging level - they're
    -- still describing the row itself, not joining in other business concepts
    datediff('day', order_purchase_timestamp, order_delivered_customer_date) as days_to_deliver,
    case when order_delivered_customer_date > order_estimated_delivery_date
         then true else false end as was_late
from {{ source('raw', 'orders') }}
