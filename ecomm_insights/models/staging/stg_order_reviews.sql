-- Note: review_comment_message stays in Portuguese here - translation happens
-- in Phase 4 via Cortex, not in staging. Staging never changes the meaning
-- of the data, only its shape/types.

select
    review_id,
    order_id,
    review_score,
    review_comment_title,
    review_comment_message,
    review_creation_date,
    review_answer_timestamp
from {{ source('raw', 'order_reviews') }}
