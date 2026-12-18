import logging
import os
from datetime import datetime, timezone

import boto3
import gspread
import pandas as pd
from google.oauth2.service_account import Credentials

logger = logging.getLogger(__name__)

# Read-only is enough, since the pipeline never writes to the sheets
SCOPES = [
    "https://www.googleapis.com/auth/spreadsheets.readonly",
    "https://www.googleapis.com/auth/drive.readonly",
]

# Default: the JSON key sits next to this script. Override with an env variable.
SERVICE_ACCOUNT_FILE = os.environ.get(
    "GOOGLE_SERVICE_ACCOUNT_FILE",
    os.path.join(os.path.dirname(__file__), "google_service_account.json"),
)

SPREADSHEET_NAMES = [
    "courier_shifts_incentives",
    "marketing_campaigns_promos",
    "restuarant_commission_contracts",
    "support_refunds_disputes",
]

S3_BUCKET = os.environ["S3_BUCKET"]


def extract_sheet_to_dataframe(name):
    """Read the first tab of one Google Sheet into a DataFrame of plain text."""
    credentials = Credentials.from_service_account_file(
        SERVICE_ACCOUNT_FILE, scopes=SCOPES
    )
    client = gspread.authorize(credentials)

    worksheet = client.open(name).sheet1

    # get_all_values keeps every cell as text, with the header as the first row.
    # Raw layer = untouched, so no type guessing here. dbt handles types later.
    rows = worksheet.get_all_values()

    if not rows:
        raise ValueError(f"Sheet '{name}' is empty")

    header, data = rows[0], rows[1:]
    df = pd.DataFrame(data, columns=header)

    logger.info("Extracted %s rows from %s", len(df), name)
    return df


def dataframe_to_parquet(df, local_parquet_path):
    df["_loaded_at"] = datetime.now(timezone.utc)
    df.to_parquet(local_parquet_path, index=False)
    logger.info("Converted %s rows to Parquet", len(df))
    return len(df)


def upload_to_s3(local_file_path, bucket_name, s3_key):
    boto3.client("s3").upload_file(local_file_path, bucket_name, s3_key)
    logger.info("Uploaded to s3://%s/%s", bucket_name, s3_key)


def extract_and_load_sheet(name):
    """Extract one sheet, write it as Parquet, upload it to S3."""
    parquet_path = f"/tmp/{name}.parquet"
    s3_key = f"raw/googlesheets/{name}/{name}.parquet"

    try:
        df = extract_sheet_to_dataframe(name)
        dataframe_to_parquet(df, parquet_path)
        upload_to_s3(parquet_path, S3_BUCKET, s3_key)
    finally:
        if os.path.exists(parquet_path):
            os.remove(parquet_path)


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO)
    for name in SPREADSHEET_NAMES:
        extract_and_load_sheet(name)
