FROM apache/airflow:3.0.6-python3.12

USER airflow

# Libraries the extractors need, in Airflow's own environment
RUN pip install --no-cache-dir gspread google-auth

# dbt in its own virtual environment, with pinned versions
RUN python -m venv /home/airflow/dbt-venv \
 && /home/airflow/dbt-venv/bin/pip install --no-cache-dir \
    "dbt-core==1.12.8" "dbt-redshift==1.11.2"