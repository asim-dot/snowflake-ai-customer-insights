-- Staging: 1:1 with the raw customers table. Only renaming/casting here,
-- no joins, no business logic - that discipline is the whole point of
-- a staging layer.

select
    customer_id,
    customer_unique_id,
    customer_zip_code_prefix::varchar as customer_zip_code_prefix,
    customer_city,
    customer_state
from {{ source('raw', 'customers') }}
