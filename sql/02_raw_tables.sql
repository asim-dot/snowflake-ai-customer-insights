-- ============================================================
-- Phase 1.1 — Raw landing tables (bronze layer)
-- These mirror the Kaggle "Brazilian E-Commerce Public Dataset by Olist"
-- CSVs column-for-column. No transformation here on purpose — raw stays raw.
-- ============================================================

USE ROLE SYSADMIN;
USE WAREHOUSE LOAD_WH;
USE DATABASE ECOMM_RAW;
USE SCHEMA LANDING;

CREATE OR REPLACE TABLE customers (
    customer_id                VARCHAR,
    customer_unique_id         VARCHAR,
    customer_zip_code_prefix   VARCHAR,
    customer_city              VARCHAR,
    customer_state             VARCHAR
);

CREATE OR REPLACE TABLE orders (
    order_id                        VARCHAR,
    customer_id                     VARCHAR,
    order_status                    VARCHAR,
    order_purchase_timestamp        TIMESTAMP_NTZ,
    order_approved_at               TIMESTAMP_NTZ,
    order_delivered_carrier_date    TIMESTAMP_NTZ,
    order_delivered_customer_date   TIMESTAMP_NTZ,
    order_estimated_delivery_date   TIMESTAMP_NTZ
);

CREATE OR REPLACE TABLE order_items (
    order_id             VARCHAR,
    order_item_id         NUMBER,
    product_id            VARCHAR,
    seller_id             VARCHAR,
    shipping_limit_date   TIMESTAMP_NTZ,
    price                 NUMBER(10,2),
    freight_value          NUMBER(10,2)
);

CREATE OR REPLACE TABLE order_payments (
    order_id               VARCHAR,
    payment_sequential     NUMBER,
    payment_type           VARCHAR,
    payment_installments   NUMBER,
    payment_value          NUMBER(10,2)
);

CREATE OR REPLACE TABLE order_reviews (
    review_id                   VARCHAR,
    order_id                    VARCHAR,
    review_score                NUMBER,
    review_comment_title        VARCHAR,   -- Portuguese, often null
    review_comment_message      VARCHAR,   -- Portuguese, translated in Phase 4
    review_creation_date         TIMESTAMP_NTZ,
    review_answer_timestamp     TIMESTAMP_NTZ
);

CREATE OR REPLACE TABLE products (
    product_id                     VARCHAR,
    product_category_name          VARCHAR,   -- Portuguese, joined to translation table below
    product_name_lenght            NUMBER,
    product_description_lenght     NUMBER,
    product_photos_qty             NUMBER,
    product_weight_g                NUMBER,
    product_length_cm               NUMBER,
    product_height_cm               NUMBER,
    product_width_cm                NUMBER
);

CREATE OR REPLACE TABLE sellers (
    seller_id                VARCHAR,
    seller_zip_code_prefix    VARCHAR,
    seller_city               VARCHAR,
    seller_state              VARCHAR
);

CREATE OR REPLACE TABLE product_category_translation (
    product_category_name          VARCHAR,
    product_category_name_english  VARCHAR
);

