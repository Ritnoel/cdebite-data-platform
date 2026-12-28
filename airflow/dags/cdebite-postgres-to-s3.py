from airflow.providers.standard.operators.python import PythonOperator
from airflow.sdk import DAG
from pendulum import DateTime

from ingestion import postgres_to_s3

tables = ["orders",
                "couriers",
                "order_items",
                "payments",
                "restaurants",
                "users",
              ]

with DAG(
    dag_id="postgres_tables",
    start_date=DateTime(2026, 11, 14),
    schedule=None
):

    for table in tables:
        PythonOperator(
            task_id=f"extract_{table}",
            python_callable=postgres_to_s3.extract_and_load_table,
            op_kwargs={"table": table}
        )
