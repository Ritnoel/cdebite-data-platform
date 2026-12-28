# CDEBite Data Platform

## Problem Statement

CDEBite is an on-demand food delivery company. As the business grows, data is generated across multiple systems, including a PostgreSQL database, application event and driver GPS data stored in Amazon S3, and operational and commercial Google Sheets.

However, this data is distributed across different sources and formats, making it difficult to bring everything together for consistent reporting and analysis. Without a unified data platform, CDEBite faces challenges in obtaining a reliable view of its operations, monitoring delivery performance, evaluating restaurant and courier performance, understanding customer behaviour, and assessing the financial impact of promotions, commissions, incentives, and refunds.

The project therefore aims to build a centralised data platform that integrates these disparate data sources, stores the raw data in a consistent format, and transforms it into reliable, analytics-ready datasets. This will enable CDEBite to make better-informed business decisions using a unified view of its operations.


---

## Table of contents

1. [Architecture](#architecture)
2. [Data sources](#data-sources)
3. [Data ingestion](#data-ingestion)
4. [Warehouse and model design](#warehouse-and-model-design)
5. [Model grain and relationships](#model-grain-and-relationships)
6. [Data quality](#data-quality)
7. [Materializations](#materializations)
8. [Orchestration with Airflow](#orchestration-with-airflow)
9. [Infrastructure with Terraform](#infrastructure-with-terraform)
10. [Observability with Elementary](#observability-with-elementary)
11. [Documentation and lineage](#documentation-and-lineage)
12. [lineage Graph](#lineage Graph)
13. [Setup](#setup)
14. [Answering the business questions](#answering-the-business-questions)
15. [Design decisions](#design-decisions)
16. [Status and known issues](#status-and-known-issues)

---

## Architecture

![CDEBite Data Platform Architecture](images/Architecture.png)

The platform integrates data from three different sources and consolidates it into an analytical warehouse.

| Layer | Technology | What it does |
|---|---|---|
| **Data Sources** | Supabase PostgreSQL, Amazon S3, Google Sheets | Provides transactional, application and operational data. |
| **Ingestion** | Python, pandas, boto3, gspread | Extracts data, prepares Parquet files and uploads them to S3. |
| **Raw Storage** | Amazon S3 | Central landing layer for extracted datasets in Parquet format. |
| **Data Warehouse** | Amazon Redshift | Stores raw datasets and provides the environment for analytical transformations. |
| **Staging** | dbt | Renames columns, casts data types and performs initial data cleaning. |
| **Intermediate** | dbt | Combines related datasets and prepares reusable business logic. |
| **Marts** | dbt | Produces analytical models for reporting and business consumption. |
| **Orchestration** | Apache Airflow | Coordinates ingestion, warehouse loading and transformation workflows. |
| **Infrastructure As Code**| Terraform| Provisions and manages AWS resources.
| **Containerization**| Docker| Provides a containerised development and execution environment.
| **Tests**| Elementary| Monitors dbt test results and model execution.

In Medallion terms, the Staging layer represents bronze, staging and intermediate represent silver, and marts represent gold.

---

## Data sources

The platform integrates 12 datasets from three main sources.

### 1. Supabase PostgreSQL

Transactional data extracted from the schema.

| Table | Description |
|---|---|
| `users` | Customer information and account details |
| `restaurants` | Restaurant information and operating locations |
| `orders` | Customer orders, amounts and order timestamps |
| `order_items` | Individual items associated with customer orders |
| `payments` | Payment transactions and payment attempts |
| `couriers` | Courier information and vehicle details |

### 2. Amazon S3

Existing Parquet datasets containing application interactions and courier location information.

| Dataset | Description |
|---|---|
| `app_events` | Application interaction events, sessions and customer activity |
| `driver_gps_pings` | Courier GPS coordinates, timestamps and movement information |

These datasets contain event-level and time-series information.

### 3. Google Sheets

Four operational and commercial spreadsheets:

| Spreadsheet | Description |
|---|---|
| `courier_shifts_incentives` | Courier shifts and incentive information |
| `marketing_campaigns_promos` | Marketing campaigns and promotional information |
| `restaurant_commission_contracts` | Restaurant commission agreements |
| `support_refunds_disputes` | Customer support cases, refunds and disputes |

---

## Data ingestion

Python scripts handle extraction from the different sources and upload the extracted data to Amazon S3.

### Ingestion workflow

1. Connect to the source system.
2. Extract the source data.
3. Load the extracted records into a pandas DataFrame.
4. Add ingestion metadata such as `_loaded_at`.
5. Convert the DataFrame into Parquet format.
6. Upload the resulting file to the appropriate S3 location.

### S3 raw data organisation

The raw datasets are organised by source and table.

```text
cdebite-data-platform-raw/
│
└── raw/
    ├── supabase/
    │   ├── orders/
    │   ├── users/
    │   ├── restaurants/
    │   ├── couriers/
    │   ├── order_items/
    │   └── payments/
    │
    ├── app_events/
    │   └── year=2026/
    │
    ├── driver_gps_pings/
    │   └── year=2026/
    │
    └── google_sheets/
        ├── courier_shifts_incentives/
        ├── marketing_campaigns_promos/
        ├── restaurant_commission_contracts/
        └── support_refunds_disputes/
```

The PostgreSQL and Google Sheets ingestion processes add `_loaded_at` metadata to track when records were extracted. The existing application and GPS datasets retain their source ingestion timestamps.

### Loading into Redshift

Amazon Redshift loads the Parquet datasets directly from Amazon S3 using the `COPY` command.

The Redshift cluster assumes an IAM role with permission to list and read objects from the raw S3 bucket.

The raw warehouse schema contains the ingested datasets and acts as the source for dbt transformations.

---

## Warehouse and model design

The warehouse uses Amazon Redshift, with dbt managing transformations through separate model layers.

### Schema organisation

| Schema | Purpose |
|---|---|
| `raw` | Original ingested datasets loaded from S3 |
| `analytics_staging` | Cleaned and standardised staging models |
| `analytics` | Default dbt target schema for models without a custom schema configuration |

The `raw` schema is treated as the source layer. dbt reads from it rather than modifying the original ingested tables.

### Model layers

| Layer | Model naming | Responsibility |
|---|---|---|
| **Staging** | `stg_*` | One model per source table. Renames columns, standardises naming and performs light cleaning. |
| **Intermediate** | `int_*` | Combines related datasets, handles aggregations and prepares reusable business logic. |
| **Marts** | `fct_*`, `dim_*` | Produces business-facing fact and dimension models. |

### Staging

The staging layer provides a consistent representation of the raw datasets.

Responsibilities include:

- Standardising column names.
- Casting columns into appropriate data types.
- Handling basic formatting inconsistencies.
- Preserving the source grain.
- Establishing and testing unique identifiers.

Staging models are designed to remain close to their respective source tables. Business-level joins and aggregations are handled downstream.

### Intermediate

The intermediate layer will combine and prepare datasets for analytical modelling.


### Marts

The mart layer will provide datasets designed around CDEBite's analytical requirements.

The final model selection and grain will be determined by the business questions and the relationships within the source data.

---

## Model grain and relationships

The grain defines what one row represents in a dataset. Establishing the grain before joining tables helps prevent duplicate records and incorrect aggregations.

---

## Data quality

dbt is used to validate the quality and consistency of transformed datasets.

### Tests

| Test | Where | What it protects |
|---|---|---|
| `unique` | Primary key columns | Ensures identifiers do not appear more than once |
| `not_null` | Primary key columns | Ensures every record has an identifier |
| `unique_combination_of_columns` | Models with composite keys | Ensures the combination of columns uniquely identifies a record |
| `accepted_values` | Categorical columns | Ensures values belong to expected categories |
| `relationships` | Foreign key columns | Checks that referenced records exist in the parent model |

### Source freshness

dbt source freshness checks monitor how recently data was loaded into the warehouse.

The freshness configuration uses the appropriate ingestion timestamp for each source:

- `_loaded_at` for datasets where ingestion metadata is added during extraction.
- `ingested_at` for application events.
- `received_at` for driver GPS pings.

The current source freshness warning threshold is two days.

### Data quality considerations

The source datasets contain potential quality challenges, including:

- Duplicate records caused by retries.
- Inconsistent naming conventions.
- Missing and null values.
- Inconsistent timestamp formats.
- Late-arriving records.
- Inconsistent casing and whitespace.
- Different numerical precision and scale.

Raw data is retained in the raw layer, while standardisation and cleaning are handled in dbt models.

---

## Materializations

dbt materializations determine how transformed models are stored in Redshift.

| Layer | Materialization | Reason |
|---|---|---|
| Staging | `view` | Light transformations over raw data; avoids storing another physical copy. |
| Intermediate | `view` | Reusable transformations that primarily feed downstream models. |
| Marts | `table` | Analytical datasets queried repeatedly by reporting and business users. |

Staging models are currently configured as views in the `analytics_staging` schema.

Materializations for intermediate and mart models will be configured as those layers are implemented.

---

## Orchestration with Airflow

Apache Airflow is used to orchestrate the platform's data workflows.

The intended pipeline sequence is:

```text
Extract data from sources
          |
          v
Upload raw data to S3
          |
          v
Load raw data into Redshift
          |
          v
Run dbt transformations
          |
          v
Run dbt tests
          |
          v
Analytics-ready datasets
```

Airflow will coordinate task dependencies, retries, execution schedules and failure handling.

The Python ingestion scripts and Airflow Docker environment have been developed. Integration of the dbt execution workflow into the Airflow DAG is still in progress.

---

## Infrastructure with Terraform

Terraform is used to provision and manage the AWS infrastructure.

Resources include:

- Amazon S3 bucket for raw data storage.
- IAM users, roles and policies.
- Redshift service role for S3 access.
- Redshift provisioned cluster.
- VPC and subnet configuration.
- Internet gateway and routing.
- Security group rules for warehouse connectivity.

Infrastructure is defined as code to make resource configuration repeatable and easier to maintain.

### IAM and security

The Redshift cluster uses an IAM role to access raw data in S3.

The role has:

- `s3:ListBucket` permission on the raw bucket.
- `s3:GetObject` permission on objects within the raw bucket.

AWS credentials and application secrets will be stored in the secrets manager on AWS.

---

## Observability with Elementary

Elementary is integrated into the dbt project to support data observability.

It provides visibility into:

- dbt test results.
- Model execution history.
- Data quality failures.
- Model health and monitoring information.


---

## Documentation and lineage

dbt documentation provides a view of the project's sources, models, tests and dependencies.

Generate and serve documentation locally:

```bash
uv run dbt docs generate
uv run dbt docs serve
```

The documentation includes:

- Source definitions.
- Model descriptions.
- Column descriptions.
- Data tests.
- Model lineage.

The lineage graph shows how data flows from the raw warehouse sources through staging and downstream transformation models.

---

![Data Lineage Graph](images/lineage_graph.png)

---

## Setup

### Requirements

- Python 3.12
- [uv](https://docs.astral.sh/uv/)
- Docker and Docker Compose
- AWS account and IAM credentials
- Amazon S3 bucket
- Amazon Redshift cluster
- Supabase PostgreSQL access
- Google service account with access to the required spreadsheets

### 1. Clone the repository

```bash
git clone <repository-url>
cd cdebite-data-platform
```

### 2. Set up Python dependencies

Create and activate a virtual environment and install the project dependencies.

For the dbt project:

```bash
cd dbt/cdebite
uv sync
```

### 3. Configure environment variables

Sensitive credentials and environment-variable values will be stored securely in AWS Secrets Manager rather than hardcoded in the project or committed to version control.

| Variable | Purpose |
|---|---|
| `DB_HOST` | Supabase PostgreSQL host |
| `DB_PORT` | Supabase connection port |
| `DB_NAME` | PostgreSQL database name |
| `DB_USER` | PostgreSQL username |
| `DB_PASS` | PostgreSQL password |
| `S3_BUCKET` | Raw S3 bucket name |
| `REDSHIFT_HOST` | Redshift cluster endpoint |
| `REDSHIFT_USER` | Redshift database username |
| `REDSHIFT_PASSWORD` | Redshift database password |

At runtime, the relevant credentials will be retrieved from AWS Secrets Manager and made available to the ingestion scripts and dbt through environment variables.

### 4. Validate the dbt connection

From the directory containing `dbt_project.yml`:

```bash
uv run dbt debug
```

### 5. Install dbt packages

```bash
uv run dbt deps
```

### 6. Run staging models

```bash
uv run dbt run --select staging
```

### 7. Run tests

```bash
uv run dbt test
```

### 8. Check source freshness

```bash
uv run dbt source freshness
```

### 9. Generate documentation

```bash
uv run dbt docs generate
uv run dbt docs serve
```

### Repository layout

```text
cdebite-data-platform/
│
├── airflow/
│   ├── dags/
│   └── docker-compose.yaml
│
├── dbt/
│   ├── cdebite/
│   │   ├── models/
│   │   │   ├── staging/
│   │   │   ├── intermediate/
│   │   │   └── marts/
│   │   ├── analyses/
│   │   ├── macros/
│   │   ├── seeds/
│   │   ├── snapshots/
│   │   ├── tests/
│   │   └── dbt_project.yml
│   ├── profiles.yml
│   └── pyproject.toml
│
├── ingestion/
│   ├── postgres_to_s3.py
│   ├── s3_to_s3.py
│   └── google_sheets_to_s3.py
│
├── infra/
│
├── .gitignore
└── README.md
```

---

## Answering the business questions

The final analytical models are intended to support the following business questions.

| Business area | Business question | Relevant datasets |
|---|---|---|
| Order performance | How many orders are placed, delivered or cancelled? | Orders |
| Revenue | How much revenue does each restaurant generate? | Orders, Restaurants |
| Customer analytics | Who are the most active customers? | Users, Orders, App Events |
| Restaurant performance | Which restaurants receive the most orders? | Restaurants, Orders, Order Items |
| Delivery performance | What factors contribute to delivery delays? | Orders, Couriers, Driver GPS Pings |
| Courier performance | How many deliveries does each courier complete? | Couriers, Orders, Courier Shifts and Incentives |
| Payment analytics | What percentage of payment attempts succeed? | Orders, Payments |
| Marketing performance | Which promotions generate the most orders? | Orders, Marketing Campaigns and Promos |
| Profitability | How do commissions, incentives, refunds and discounts affect order profitability? | Orders, Payments, Restaurant Commission Contracts, Courier Shifts and Incentives, Support Refunds and Disputes |

These questions guide the design of intermediate models and final marts.

---

## Design decisions

| Decision | Reason |
|---|---|
| Amazon S3 as the raw storage layer | Provides centralised, durable object storage for datasets from multiple sources. |
| Parquet as the storage format | Columnar storage supports efficient analytical reads and is compatible with Redshift. |
| Separate raw and analytical schemas | Preserves the original ingested data and separates it from transformed datasets. |
| dbt for transformations | Provides modular SQL models, reusable logic, testing and documentation. |
| Staging models remain close to source tables | Makes transformations traceable and avoids changing the original grain too early. |
| Explicit grain definition | Helps prevent duplicate records and incorrect aggregations during joins. |
| Terraform for AWS infrastructure | Keeps infrastructure configuration version-controlled and repeatable. |
| IAM role for Redshift S3 access | Allows Redshift to access S3 without embedding AWS access keys in SQL commands. |
| Docker for Airflow | Provides a consistent containerised orchestration environment. |
| AWS Secrets Manager | Keeps sensitive configuration outside version control. |

---

## Status and known issues

### Implemented

- [x] Python ingestion scripts for Supabase PostgreSQL, Amazon S3 and Google Sheets.
- [x] Extraction of PostgreSQL datasets into Parquet.
- [x] Raw data storage in Amazon S3.
- [x] Google Sheets extraction and S3 upload workflow.
- [x] Terraform AWS infrastructure provisioning.
- [x] IAM role and policy configuration for Redshift S3 access.
- [x] Amazon Redshift provisioned cluster setup.
- [x] Raw schema and tables created in Redshift.
- [x] Parquet data loading from S3 into Redshift.
- [x] dbt project configured and connected to Redshift.
- [x] dbt source definitions for the 12 datasets.
- [x] Initial staging models.
- [x] Staging model configuration and source freshness checks.
- [x] dbt tests and Elementary integration.
- [x] dbt documentation and lineage generation.
- [x] Complete intermediate models.
- [x] Develop analytical fact and dimension marts.
- [x] Expand data quality tests across all models.
- [x] Validate model grains, join relationships and aggregations.
- [x] Integrate dbt execution into Airflow DAGs.
- [x] Complete end-to-end pipeline orchestration.

### In progress / next steps

- [ ] Configure and validate CI/CD workflows.
- [ ] Configure secrets manager for sensitive credentials and environment variables.
- [ ] Derive insights from dataset.
- [ ] Finalise documentation and business reporting outputs.

---

**Project:** CDEBite Data Platform  
**Role:** Consulting Data Engineer  
**Domain:** Data Engineering | Food Delivery Analytics  
**Cloud Provider:** Amazon Web Services (AWS)