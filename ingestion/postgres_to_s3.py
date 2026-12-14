
import os
import logging
from datetime import datetime, timezone

import boto3
import pandas as pd
import psycopg2
from psycopg2 import sql


# 1. CONFIGURATION

DB_CONFIG = {
    "host": os.environ["DB_HOST"],
    "port": os.environ.get("DB_PORT", "5432"),
    "dbname": os.environ["DB_NAME"],
    "user": os.environ["DB_USER"],
    "password": os.environ["DB_PASS"],
    "sslmode": "require",
}

S3_BUCKET = os.environ["S3_BUCKET"]
SOURCE_SCHEMA = "cde_capstone_project"

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)


# 2. EXTRACT DATA FROM POSTGRESQL


def extract_table_to_dataframe(
    table,
    watermark_column=None,
    start_date=None,
    end_date=None,
):
    
    """Extract data from PostgreSQL into a Pandas DataFrame."""

    conn = psycopg2.connect(**DB_CONFIG)

    try:
        with conn.cursor() as cursor:

            if start_date is None or end_date is None:
                query = sql.SQL("""
                        SELECT *
                        FROM {}.{}
                """).format(
                    sql.Identifier(SOURCE_SCHEMA),
                    sql.Identifier(table),
                )

                cursor.execute(query)

            else:
                if watermark_column is None:
                    raise ValueError("watermark_column is required for incremental extraction")
                query = sql.SQL("""
                        SELECT *
                        FROM {}.{}
                        WHERE {} >= %s
                          AND {} < %s
                """).format(
                    sql.Identifier(SOURCE_SCHEMA),
                    sql.Identifier(table),
                    sql.Identifier(watermark_column),
                    sql.Identifier(watermark_column),
                )

                cursor.execute(query, (start_date, end_date))

            # get the column names from postgresql
            columns = [description.name for description in cursor.description]

            # fetch the records
            rows = cursor.fetchall()

            # create a dataframe
            df = pd.DataFrame.from_records(rows, columns=columns)

        logger.info("Extracted %s rows from %s", len(df), table)

        return df

    finally:
        conn.close()


def dataframe_to_parquet(df, local_parquet_path):

    df["_loaded_at"] = datetime.now(timezone.utc)

    df.to_parquet(
        local_parquet_path,
        index=False,
    )

    logger.info("Converted %s rows to Parquet", len(df))

    return len(df)


# 4. UPLOAD PARQUET TO S3

def upload_to_s3(local_file_path, bucket_name, s3_key):

    s3 = boto3.client("s3")

    s3.upload_file(
        local_file_path,
        bucket_name,
        s3_key,
    )

    logger.info("Uploaded to s3://%s/%s", bucket_name, s3_key)


def extract_and_load_table(table):
    """Extract one table, write it as Parquet, upload it to S3."""
    parquet_path = f"/tmp/{table}.parquet"
    s3_key = f"raw/supabase/{table}/{table}.parquet"

    try:
        df = extract_table_to_dataframe(table)
        dataframe_to_parquet(df, parquet_path)
        upload_to_s3(parquet_path, S3_BUCKET, s3_key)
    finally:
        if os.path.exists(parquet_path):
            os.remove(parquet_path)


# 5. RUN THE PIPELINE


if __name__ == "__main__":

    tables = ["orders",
                "couriers",
                "order_items",
                "payments",
                "restaurants",
                "users",
              ]

    for table in tables:
        extract_and_load_table(table)
