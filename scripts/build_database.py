"""
build_database.py
Creates database/retail_sales.db (SQLite) from the CSVs in /data,
applying the schema in sql/01_schema.sql and adding indexes for
join performance.

Run:
    python scripts/build_database.py
"""

import sqlite3
import pandas as pd
import os

DB_PATH = "database/retail_sales.db"
SCHEMA_PATH = "sql/01_schema.sql"

if os.path.exists(DB_PATH):
    os.remove(DB_PATH)

conn = sqlite3.connect(DB_PATH)
cur = conn.cursor()

with open(SCHEMA_PATH) as f:
    cur.executescript(f.read())
conn.commit()

# Load CSVs into their tables
tables = {
    "dim_customers": "data/customers.csv",
    "dim_products": "data/products.csv",
    "dim_stores": "data/stores.csv",
    "fact_transactions": "data/transactions.csv",
}

for table, csv_path in tables.items():
    df = pd.read_csv(csv_path)
    df.to_sql(table, conn, if_exists="append", index=False)
    print(f"Loaded {len(df):,} rows into {table}")

conn.commit()

# Sanity check row counts
for table in tables:
    n = cur.execute(f"SELECT COUNT(*) FROM {table}").fetchone()[0]
    print(f"{table}: {n:,} rows in DB")

conn.close()
print(f"\nDatabase ready at {DB_PATH}")
