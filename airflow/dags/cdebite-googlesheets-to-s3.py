from airflow.providers.standard.operators.python import PythonOperator
from airflow.sdk import DAG
from pendulum import DateTime

from ingestion import googlesheets_to_s3

SPREADSHEET_NAMES = [
    "courier_shifts_incentives",
    "marketing_campaigns_promos",
    "restuarant_commission_contracts",
    "support_refunds_disputes",
]

with DAG(
    dag_id="google_sheets",
    start_date=DateTime(2026, 11, 14),
    schedule=None
):

    for name in SPREADSHEET_NAMES:
        PythonOperator(
            task_id=f"extract_{name}",
            python_callable=googlesheets_to_s3.extract_and_load_sheet,
            op_kwargs={"name": name}
        )
