-- Rolls the review-level enrichment up to product level - this is
-- what the Streamlit app (Phase 6) will actually query, same pattern
-- as the other marts.

select
    oi.product_id,
    count(*) as review_count,
    round(avg(r.sentiment_score), 3) as avg_sentiment_score,
    sum(case when r.sentiment_label = 'positive' then 1 else 0 end) as positive_reviews,
    sum(case when r.sentiment_label = 'negative' then 1 else 0 end) as negative_reviews,
    sum(case when r.sentiment_label = 'neutral' then 1 else 0 end) as neutral_reviews,
    mode(r.category) as top_category
from {{ ref('review_sentiment_enriched') }} r
inner join {{ ref('stg_order_items') }} oi on r.order_id = oi.order_id
group by 1
