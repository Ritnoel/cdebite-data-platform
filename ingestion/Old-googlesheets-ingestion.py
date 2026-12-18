import gspread
from google.oauth2.service_account import Credentials
import pandas as pd
from datetime import datetime, timezone
import boto3
import os

SERVICE_ACCOUNT_FILE = 'google_service_account.json'

SCOPES = [
        "https://www.googleapis.com/auth/spreadsheets",
        "https://www.googleapis.com/auth/drive.readonly"
]

SPREADSHEET_NAMES = [
    'courier_shifts_incentives',
    'marketing_campaigns_promos',
    'restuarant_commission_contracts',
    'support_refunds_disputes'
]

S3_BUCKET = os.environ["S3_BUCKET"]


def extract_google_sheets_to_dataframe():

    credentials = Credentials.from_service_account_file(SERVICE_ACCOUNT_FILE, scopes=SCOPES)
    client = gspread.authorize(credentials)

    dataframes = {}

    for name in SPREADSHEET_NAMES:

        spreadsheet = client.open(name)
        worksheet = spreadsheet.sheet1

        data = worksheet.get_all_records()
        df = pd.DataFrame(data)

        dataframes[name] = df

        print(f"{name}: {len(df)} rows extracted")

    return dataframes


def dataframe_to_parquet(df, local_parquet_path):

    df["_loaded_at"] = datetime.now(timezone.utc)
    
    df.to_parquet(
        local_parquet_path,
        index=False,
    )

    print(f"Converted {len(df)} rows to Parquet")

    return len(df)


def upload_to_s3(local_file_path, bucket_name, s3_key):

    s3 = boto3.client("s3")

    s3.upload_file(
        local_file_path,
        bucket_name,
        s3_key,
    )

    print("Uploaded to s3")


if __name__ == "__main__":

    dataframes = extract_google_sheets_to_dataframe()

    for name, df in dataframes.items():

        parquet_path = f"{name}.parquet"
        s3_key = f"raw/googlesheets/{name}/{name}.parquet"

        dataframe_to_parquet(df, parquet_path)
        upload_to_s3(
                        parquet_path,
                        S3_BUCKET,
                        s3_key,
                    )

        os.remove(parquet_path)
    print(dataframes)

# print(dataframes["courier_shifts_incentives"].head())
