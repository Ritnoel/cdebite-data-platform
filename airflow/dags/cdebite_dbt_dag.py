import logging
import os
from datetime import datetime, timedelta

import requests
from airflow.providers.standard.operators.bash import BashOperator
from airflow.sdk import DAG

log = logging.getLogger(__name__)

DBT_DIR = "/opt/airflow/dbt/cdebite"
DBT_ARGS = f"--project-dir {DBT_DIR} --profiles-dir {DBT_DIR}"


def notify_failure(context):
    """Runs when the task fails for good (after all retries)."""
    ti = context["task_instance"]
    message = f"Airflow failure: {ti.dag_id}.{ti.task_id} (run {ti.run_id})"
    log.error(message)

    webhook = os.environ.get("SLACK_WEBHOOK_URL")
    if webhook:
        requests.post(webhook, json={"text": message}, timeout=10)


with DAG(
    dag_id="cdebite_dbt_pipeline",
    description="Run CDEBite dbt transformations in Redshift",
    start_date=datetime(2026, 12, 27),
    schedule=None,
    catchup=False,
    max_active_runs=1,
    default_args={
        "retries": 2,
        "retry_delay": timedelta(minutes=2),
        "execution_timeout": timedelta(minutes=30),
        "on_failure_callback": notify_failure,
    },
    tags=["cdebite", "dbt", "redshift"],
) as dag:

    dbt_build = BashOperator(
        task_id="run_dbt_build",
        bash_command=(
            "set -e\n"
            "export PATH=/home/airflow/dbt-venv/bin:$PATH\n"
            f"dbt deps {DBT_ARGS}\n"
            f"dbt build {DBT_ARGS}\n"
        ),
        cwd=DBT_DIR,
    )
