"""Safely add new columns to existing SQLite database without data loss."""
from sqlalchemy import text
import database


def run():
    new_columns = [
        ("users",    "google_id",            "TEXT"),
        ("users",    "picture",              "TEXT DEFAULT ''"),
        ("users",    "auth_provider",        "TEXT DEFAULT 'email'"),
        ("users",    "password_hash",        "TEXT"),
        ("users",    "is_subscribed",        "INTEGER DEFAULT 0"),
        ("users",    "subscription_expires", "TEXT"),
        ("users",    "phone",                "TEXT"),
        ("users",    "sms_key",              "TEXT"),
        ("loans",    "amount_spent",         "REAL DEFAULT 0.0"),
        ("projects", "amount_spent",         "REAL DEFAULT 0.0"),
        ("expenses", "source",               "TEXT DEFAULT 'manual'"),
    ]

    new_tables = [
        # usage_logs — daily AI usage tracking
        """CREATE TABLE IF NOT EXISTS usage_logs (
            id             INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id        INTEGER NOT NULL REFERENCES users(id),
            date           TEXT NOT NULL,
            chat_count     INTEGER DEFAULT 0,
            ai_recs_count  INTEGER DEFAULT 0
        )""",
        # usage_month_logs — monthly counters
        """CREATE TABLE IF NOT EXISTS usage_month_logs (
            id                      INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id                 INTEGER NOT NULL REFERENCES users(id),
            month                   TEXT NOT NULL,
            expense_analysis_count  INTEGER DEFAULT 0
        )""",
    ]

    with database.engine.connect() as conn:
        # Add columns to existing tables
        for table, col, col_type in new_columns:
            try:
                conn.execute(text(f"ALTER TABLE {table} ADD COLUMN {col} {col_type}"))
                conn.commit()
                print(f"  ✓ Added {table}.{col}")
            except Exception:
                pass  # column already exists — safe to ignore

        # Create new tables if they don't exist
        for ddl in new_tables:
            try:
                conn.execute(text(ddl))
                conn.commit()
                table_name = ddl.split("EXISTS")[1].strip().split()[0]
                print(f"  ✓ Created table {table_name}")
            except Exception as e:
                print(f"  ⚠ Table DDL skipped: {e}")

    print("  DB migration complete.")
