-- The one place a join is justified at staging level: the category
-- translation table exists purely to fix a raw data quality issue
-- (Portuguese category names), not to add business logic.

select
    p.product_id,
    coalesce(t.product_category_name_english, p.product_category_name) as product_category,
    p.product_name_lenght as product_name_length,
    p.product_description_lenght as product_description_length,
    p.product_photos_qty,
    p.product_weight_g,
    p.product_length_cm,
    p.product_height_cm,
    p.product_width_cm
from {{ source('raw', 'products') }} p
left join {{ source('raw', 'product_category_translation') }} t
    on p.product_category_name = t.product_category_name
