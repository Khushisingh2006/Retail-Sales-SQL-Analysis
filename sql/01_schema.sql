-- ============================================================
-- 01_schema.sql
-- Star-schema for the Retail Sales SQL Analysis project.
-- 3 dimension tables + 1 fact table (50,000+ rows).
-- Compatible with SQLite (used for this repo) and portable to
-- PostgreSQL / MySQL with minor type tweaks (see notes at bottom).
-- ============================================================

DROP TABLE IF EXISTS fact_transactions;
DROP TABLE IF EXISTS dim_customers;
DROP TABLE IF EXISTS dim_products;
DROP TABLE IF EXISTS dim_stores;

CREATE TABLE dim_customers (
    customer_id       INTEGER PRIMARY KEY,
    customer_name     TEXT NOT NULL,
    gender            TEXT,
    age               INTEGER,
    city              TEXT,
    state             TEXT,
    signup_date       DATE,
    customer_segment  TEXT
);

CREATE TABLE dim_products (
    product_id     INTEGER PRIMARY KEY,
    product_name   TEXT NOT NULL,
    category       TEXT,
    sub_category   TEXT,
    unit_price     REAL,
    unit_cost      REAL
);

CREATE TABLE dim_stores (
    store_id     INTEGER PRIMARY KEY,
    store_name   TEXT NOT NULL,
    city         TEXT,
    state        TEXT,
    region       TEXT,
    store_type   TEXT
);

CREATE TABLE fact_transactions (
    transaction_id    INTEGER PRIMARY KEY,
    order_id          INTEGER,
    customer_id       INTEGER REFERENCES dim_customers(customer_id),
    product_id        INTEGER REFERENCES dim_products(product_id),
    store_id          INTEGER REFERENCES dim_stores(store_id),
    transaction_date  DATE,
    quantity          INTEGER,
    unit_price        REAL,
    discount_pct      INTEGER,
    discount_amount   REAL,
    total_amount      REAL,
    profit            REAL,
    payment_mode      TEXT,
    channel           TEXT
);

-- Indexes for join / filter performance
CREATE INDEX idx_txn_customer  ON fact_transactions(customer_id);
CREATE INDEX idx_txn_product   ON fact_transactions(product_id);
CREATE INDEX idx_txn_store     ON fact_transactions(store_id);
CREATE INDEX idx_txn_date      ON fact_transactions(transaction_date);
CREATE INDEX idx_txn_order     ON fact_transactions(order_id);

-- ------------------------------------------------------------
-- Notes for PostgreSQL / MySQL portability:
--   - SQLite has no native DATE type (stored as TEXT 'YYYY-MM-DD');
--     in Postgres/MySQL use DATE and cast on load.
--   - REAL -> NUMERIC(12,2) recommended in Postgres for money columns.
--   - AUTOINCREMENT not used here since IDs are pre-generated in the CSVs.
-- ------------------------------------------------------------
