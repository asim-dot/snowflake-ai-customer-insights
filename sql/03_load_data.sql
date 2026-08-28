USE ROLE SYSADMIN;
USE WAREHOUSE LOAD_WH;
USE DATABASE ECOMM_RAW;
USE SCHEMA LANDING;
 
-- ---- File format ----
CREATE OR REPLACE FILE FORMAT csv_ff
  TYPE = 'CSV'
  FIELD_DELIMITER = ','
  SKIP_HEADER = 1
  FIELD_OPTIONALLY_ENCLOSED_BY = '"'
  NULL_IF = ('', 'NULL', 'null')
  EMPTY_FIELD_AS_NULL = TRUE
  ENCODING = 'UTF8';   -- important: Portuguese accented characters need UTF8, not the default
 
-- ---- Internal stage ----
CREATE OR REPLACE STAGE raw_stage
  FILE_FORMAT = csv_ff
  COMMENT = 'Landing zone for Olist CSVs before COPY INTO';

--------------------------------------------------------------------

COPY INTO customers
  FROM @raw_stage/olist_customers_dataset.csv
  FILE_FORMAT = (FORMAT_NAME = csv_ff)
  ON_ERROR = 'ABORT_STATEMENT';
 
-- ---- order_items ----
COPY INTO order_items
  FROM @raw_stage/olist_order_items_dataset.csv
  FILE_FORMAT = (FORMAT_NAME = csv_ff)
  ON_ERROR = 'ABORT_STATEMENT';
 
-- ---- order_payments ----
COPY INTO order_payments
  FROM @raw_stage/olist_order_payments_dataset.csv
  FILE_FORMAT = (FORMAT_NAME = csv_ff)
  ON_ERROR = 'ABORT_STATEMENT';
 
-- ---- order_reviews ----
COPY INTO order_reviews
  FROM @raw_stage/olist_order_reviews_dataset.csv
  FILE_FORMAT = (FORMAT_NAME = csv_ff)
  ON_ERROR = 'ABORT_STATEMENT';
 
-- ---- products ----
COPY INTO products
  FROM @raw_stage/olist_products_dataset.csv
  FILE_FORMAT = (FORMAT_NAME = csv_ff)
  ON_ERROR = 'ABORT_STATEMENT';
 
-- ---- sellers ----
COPY INTO sellers
  FROM @raw_stage/olist_sellers_dataset.csv
  FILE_FORMAT = (FORMAT_NAME = csv_ff)
  ON_ERROR = 'ABORT_STATEMENT';
 
-- ---- product_category_translation ----
COPY INTO product_category_translation
  FROM @raw_stage/product_category_name_translation.csv
  FILE_FORMAT = (FORMAT_NAME = csv_ff)
  ON_ERROR = 'ABORT_STATEMENT';
 
SELECT 'customers' AS tbl, COUNT(*) AS row_count FROM customers
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'order_payments', COUNT(*) FROM order_payments
UNION ALL SELECT 'order_reviews', COUNT(*) FROM order_reviews
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'sellers', COUNT(*) FROM sellers
UNION ALL SELECT 'product_category_translation', COUNT(*) FROM product_category_translation;
