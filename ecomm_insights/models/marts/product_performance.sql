select
    p.product_id,
    p.product_category,
    count(distinct oi.order_id) as times_ordered,
    sum(oi.price) as total_revenue,
    avg(oi.price) as avg_price,
    avg(r.review_score) as avg_review_score
from {{ ref('stg_products') }} p
left join {{ ref('stg_order_items') }} oi on p.product_id = oi.product_id
left join {{ ref('stg_order_reviews') }} r on oi.order_id = r.order_id
group by 1, 2
