import os

import boto3
from dotenv import load_dotenv

load_dotenv()


def s3_to_s3():

    source_s3 = boto3.client(
        "s3",
        aws_access_key_id=os.environ["S3_SOURCE_AWS_ACCESS_KEY_ID"],
        aws_secret_access_key=os.environ["S3_SOURCE_AWS_SECRET_ACCESS_KEY"],
        region_name="eu-central-1"
    )

    destination_s3 = boto3.client("s3")

    source_bucket = "cde-capstone-project"
    destination_bucket = "cdebite-data-platform-raw"

    paginator = source_s3.get_paginator('list_objects_v2')
    # page_iterator = paginator.paginate(Bucket=source_bucket, Prefix='app_events/')

    prefixes = ["cdebite/app_events/", "cdebite/driver_gps_pings/"]

    count = 0

    for prefix in prefixes:
        page_iterator = paginator.paginate(
            Bucket=source_bucket,
            Prefix=prefix,
            # PaginationConfig={"MaxItems": 10},
        )

        for page in page_iterator:
            for obj in page.get("Contents", []):
                source_key = obj["Key"]
                relative_key = source_key.removeprefix("cdebite/")
                destination_key = f"raw/s3/{relative_key}"

                destination_s3.upload_fileobj(
                    source_s3.get_object(
                        Bucket=source_bucket,
                        Key=source_key
                    )["Body"],
                    destination_bucket,
                    destination_key

                )
                count += 1

    print(f"{count} files copied")


if __name__ == "__main__":

    s3_to_s3()
