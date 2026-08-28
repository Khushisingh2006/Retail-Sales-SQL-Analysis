"""
run_queries.py
Parses sql/02_kpi_queries.sql, runs every labeled query (Q1, Q2, ...)
against database/retail_sales.db, and writes a formatted results
report to reports/kpi_report.md. Also prints a pass/fail summary so
you can confirm every query actually executes cleanly.

Run:
    python scripts/run_queries.py
"""

import re
import sqlite3
import pandas as pd

pd.set_option("display.float_format", lambda x: f"{x:,.2f}")

DB_PATH = "database/retail_sales.db"
SQL_PATH = "sql/02_kpi_queries.sql"
REPORT_PATH = "reports/kpi_report.md"

with open(SQL_PATH) as f:
    sql_text = f.read()

# Split into individual queries using "-- Qn." markers
pattern = re.compile(r"--\s*(Q\d+)\.\s*(.+?)\n(.*?)(?=(?:\n-- Q\d+\.)|\Z)", re.S)
matches = pattern.findall(sql_text)

conn = sqlite3.connect(DB_PATH)

report_lines = ["# Retail Sales SQL Analysis — KPI Report\n",
                 f"Generated from `{DB_PATH}` — {len(matches)} queries executed.\n"]

passed, failed = 0, 0

for qid, title, body in matches:
    # strip trailing section banners / comments accidentally captured
    query = body.strip()
    query = re.sub(r"^--.*$", "", query, flags=re.M).strip()
    if not query:
        continue
    try:
        df = pd.read_sql_query(query, conn)
        passed += 1
        display_df = df.head(10)
        report_lines.append(f"\n## {qid}. {title.strip()}\n")
        report_lines.append(f"```sql\n{query}\n```\n")
        report_lines.append(display_df.to_markdown(index=False, floatfmt=",.2f"))
        report_lines.append(f"\n*({len(df)} row(s) returned{', showing first 10' if len(df) > 10 else ''})*\n")
        print(f"[OK]   {qid}: {title.strip()[:60]}  ->  {len(df)} rows")
    except Exception as e:
        failed += 1
        report_lines.append(f"\n## {qid}. {title.strip()}\n\n**ERROR:** {e}\n")
        print(f"[FAIL] {qid}: {title.strip()[:60]}  ->  {e}")

conn.close()

with open(REPORT_PATH, "w") as f:
    f.write("\n".join(report_lines))

print(f"\n{passed} passed, {failed} failed. Report written to {REPORT_PATH}")
