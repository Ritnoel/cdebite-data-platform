from airflow.sdk import DAG
from pendulum import DateTime
from airflow.providers.standard.operators.python import PythonOperator
from ingestion import source_s3_to_destination_s3


with DAG(
    dag_id="s3_tables",
    start_date=DateTime(2026, 11, 14),
    schedule=None
):

    extract_and_loads3 = PythonOperator(
        task_id="extract_and_loadS3",
        python_callable=source_s3_to_destination_s3.s3_to_s3,
    )
