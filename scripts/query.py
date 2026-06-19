#!/usr/bin/env python3
"""Run a BigQuery SQL query against the itandi-data project."""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

from google.cloud import bigquery

DEFAULT_PROJECT = "itandi-data"


def run_query(
    sql: str,
    *,
    project: str = DEFAULT_PROJECT,
    max_rows: int | None = None,
) -> None:
    client = bigquery.Client(project=project)
    job = client.query(sql)
    rows = job.result(max_results=max_rows)

    if rows.total_rows == 0:
        print("(no rows)")
        return

    fieldnames = [field.name for field in rows.schema]
    print("\t".join(fieldnames))
    for row in rows:
        print("\t".join(str(row[name]) for name in fieldnames))


def main() -> int:
    parser = argparse.ArgumentParser(description="Run a BigQuery query")
    parser.add_argument(
        "sql",
        nargs="?",
        help="SQL query string (omit when using --file)",
    )
    parser.add_argument(
        "-f",
        "--file",
        type=Path,
        help="Path to a .sql file",
    )
    parser.add_argument(
        "-p",
        "--project",
        default=DEFAULT_PROJECT,
        help=f"GCP project ID (default: {DEFAULT_PROJECT})",
    )
    parser.add_argument(
        "-n",
        "--max-rows",
        type=int,
        default=None,
        help="Maximum number of rows to print",
    )
    args = parser.parse_args()

    if args.file:
        sql = args.file.read_text(encoding="utf-8")
    elif args.sql:
        sql = args.sql
    else:
        sql = sys.stdin.read()

    if not sql.strip():
        parser.error("Provide SQL via argument, --file, or stdin")

    run_query(sql, project=args.project, max_rows=args.max_rows)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
