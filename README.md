# CDEBite Data Platform

## Problem Statement

CDEBite is an on-demand food delivery company. As the business grows, data is generated across multiple systems, including a PostgreSQL database, application event and driver GPS data stored in Amazon S3, and operational and commercial Google Sheets.

However, this data is distributed across different sources and formats, making it difficult to bring everything together for consistent reporting and analysis.

Without a unified data platform, CDEBite faces challenges in obtaining a reliable view of its operations, monitoring delivery performance, evaluating restaurant and courier performance, understanding customer behaviour, and assessing the financial impact of promotions, commissions, incentives and refunds.

This project aims to build a centralised data platform that integrates these disparate data sources, stores raw data in a consistent format, and transforms it into reliable, analytics-ready datasets. The resulting platform provides a unified foundation for business intelligence and better-informed operational decisions.

---

## Table of Contents

1. [Architecture](#architecture)
2. [Data Sources](#data-sources)
3. [Data Ingestion](#data-ingestion)
4. [Warehouse and Model Design](#warehouse-and-model-design)
5. [Model Grain and Relationships](#model-grain-and-relationships)
6. [Data Quality](#data-quality)
7. [Materializations](#materializations)
8. [Orchestration with Airflow](#orchestration-with-airflow)
9. [Infrastructure with Terraform](#infrastructure-with-terraform)
10. [Observability with Elementary](#observability-with-elementary)
11. [Documentation and Lineage](#documentation-and-lineage)
12. [Setup](#setup)
13. [Answering the Business Questions](#answering-the-business-questions)
14. [Design Decisions](#design-decisions)
15. [CI/CD](#cicd)
16. [Status and Known Issues](#status-and-known-issues)

---

## Architecture

![CDEBite Data Platform Architecture](images/Architecture.png)

The platform integrates data from three different sources and consolidates it into an analytical warehouse.

| Layer | Technology | Responsibility |
|---|---|---|
| Data Sources | Supabase PostgreSQL, Amazon S3, Google Sheets | Provides transactional, application and operational data. |
| Ingestion | Python, pandas, boto3, gspread | Extracts source data, prepares Parquet files and uploads them to S3. |
| Raw Storage | Amazon S3 | Central landing layer for extracted datasets in Parquet format. |
| Data Warehouse | Amazon Redshift | Stores raw datasets and supports analytical transformations. |
| Staging | dbt | Renames columns, casts data types and performs initial data cleaning. |
| Intermediate | dbt | Combines related datasets and prepares reusable business logic. |
| Marts | dbt | Produces analytical fact and dimension models. |
| Orchestration | Apache Airflow | Orchestrates data workflows and dbt transformations. |
| Infrastructure as Code | Terraform | Provisions and manages AWS resources. |
| Containerization | Docker | Provides a consistent containerised execution environment. |
| Data Observability | Elementary | Provides visibility into dbt test results and model execution. |
| CI/CD | GitHub Actions | Automates code quality checks and Docker image publishing. |

### Medallion Architecture

The platform follows the Medallion Architecture:

- **Bronze:** Raw data stored in Amazon S3 and loaded into the Redshift `raw` schema.
- **Silver:** dbt staging and intermediate models, where data is standardised, cleaned and combined.
- **Gold:** dbt fact and dimension marts designed for analytical queries and business reporting.

---

## Data Sources

The platform integrates 12 datasets from three main sources.

### 1. Supabase PostgreSQL

Transactional data extracted from the `cde_capstone_project` schema.

| Table | Description |
|---|---|
| `users` | Customer information and account details. |
| `restaurants` | Restaurant information and operating locations. |
| `orders` | Customer orders, amounts and timestamps. |
| `order_items` | Individual items associated with customer orders. |
| `payments` | Payment transactions and payment attempts. |
| `couriers` | Courier information and vehicle details. |

### 2. Amazon S3

Existing Parquet datasets containing application interactions and courier location information.

| Dataset | Description |
|---|---|
| `app_events` | Application interaction events, sessions and customer activity. |
| `driver_gps_pings` | Courier GPS coordinates, timestamps and movement information. |

These datasets contain event-level and time-series information.

### 3. Google Sheets

Four operational and commercial spreadsheets:

| Spreadsheet | Description |
|---|---|
| `courier_shifts_incentives` | Courier shifts and incentive information. |
| `marketing_campaigns_promos` | Marketing campaigns and promotional information. |
| `restaurant_commission_contracts` | Restaurant commission agreements. |
| `support_refunds_disputes` | Customer support cases, refunds and disputes. |

---

## Data Ingestion

Python scripts handle extraction from the different sources and upload the extracted data to Amazon S3.

### Ingestion Workflow

1. Connect to the source system.
2. Extract source data.
3. Load extracted records into a pandas DataFrame.
4. Add ingestion metadata such as `_loaded_at`, where applicable.
5. Convert the DataFrame into Parquet format.
6. Upload the resulting file to the appropriate S3 location.

### S3 Raw Data Organisation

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

The Redshift `raw` schema contains the ingested datasets and serves as the source layer for dbt transformations.

---

## Warehouse and Model Design

The warehouse uses Amazon Redshift, with dbt managing transformations through separate model layers.

### Schema Organisation

| Schema | Purpose |
|---|---|
| `raw` | Original ingested datasets loaded from S3. |
| `analytics_staging` | Cleaned and standardised staging models. |
| `analytics` | Intermediate and analytical models, including fact and dimension marts. |

The `raw` schema is treated as the source layer. dbt reads from it rather than modifying the original ingested tables.

### Model Layers

| Layer | Model Naming | Responsibility |
|---|---|---|
| Staging | `stg_*` | One model per source table. Renames columns, standardises naming and performs light cleaning. |
| Intermediate | `int_*` | Combines related datasets, handles aggregations and prepares reusable business logic. |
| Marts | `fct_*`, `dim_*` | Produces business-facing fact and dimension models. |

### Staging

The staging layer provides a consistent representation of the raw datasets.

Responsibilities include:

- Standardising column names.
- Casting columns into appropriate data types.
- Handling basic formatting inconsistencies.
- Preserving the source grain.
- Establishing and testing unique identifiers where appropriate.

Staging models remain close to their respective source tables. Business-level joins and aggregations are handled downstream.

### Intermediate

The intermediate layer combines and prepares datasets for analytical modelling.

It contains reusable business logic, including:

- Order and order-item aggregations.
- Payment aggregations by order.
- Enriched order information.
- Driver GPS information aggregated by order.
- Restaurant commission calculations.
- Marketing promotion information.
- Courier shift and incentive information.

### Marts

The mart layer provides datasets designed around CDEBite's analytical requirements.

The current analytical marts include:

| Model | Description |
|---|---|
| `fct_orders` | Order-level fact model for analysing order performance and related metrics. |
| `dim_customers` | Customer dimension. |
| `dim_restaurants` | Restaurant dimension. |
| `dim_couriers` | Courier dimension. |

The marts are built from the intermediate and staging layers to provide a more accessible structure for analytical queries.

---

## Model Grain and Relationships

The grain defines what one row represents in a dataset. Establishing the grain before joining tables helps prevent duplicate records and incorrect aggregations.

The project considers the grain of source and transformed datasets before combining them.

Examples include:

- Orders: one record per order.
- Order items: one record per order item.
- Payments: one record per payment transaction or attempt.
- Customers: one record per customer in the customer dimension.
- Restaurants: one record per restaurant in the restaurant dimension.
- Couriers: one record per courier in the courier dimension.

Intermediate aggregations are used where necessary to bring datasets to compatible grains before joining them.

This helps avoid unintended row multiplication and incorrect business metrics.

---

## Data Quality

dbt is used to validate the quality and consistency of transformed datasets.

### Tests

| Test | Where | What It Protects |
|---|---|---|
| `unique` | Primary key columns | Ensures identifiers do not appear more than once. |
| `not_null` | Primary key columns | Ensures every record has an identifier. |
| `unique_combination_of_columns` | Models with composite keys | Ensures a combination of columns uniquely identifies a record. |
| `accepted_values` | Categorical columns | Ensures values belong to expected categories. |
| `relationships` | Foreign key columns | Checks that referenced records exist in the parent model. |

### Source Freshness

dbt source freshness checks monitor how recently data was loaded into the warehouse.

The freshness configuration uses the appropriate ingestion timestamp for each source:

- `_loaded_at` for datasets where ingestion metadata is added during extraction.
- `ingested_at` for application events.
- `received_at` for driver GPS pings.

The current source freshness warning threshold is two days.

### Data Quality Considerations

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

The project uses views for upstream transformations and tables for analytical marts, separating lightweight transformations from business-facing datasets.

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

Airflow coordinates task dependencies, retries, execution schedules and failure handling.

The Airflow environment is containerised using Docker Compose. The dbt project is mounted into the Airflow environment, allowing dbt commands to execute from Airflow tasks.

The `cdebite_dbt_dag` has been implemented and successfully executed. It runs dbt dependencies and transformations within the Airflow environment.

The broader ingestion-to-warehouse-to-transformation workflow is still being developed as a fully integrated orchestration pipeline.

---

## Infrastructure with Terraform

Terraform is used to provision and manage the AWS infrastructure.

Resources provisioned include:

- Amazon S3 bucket for raw data storage.
- IAM users, roles and policies.
- Redshift service role for S3 access.
- Redshift provisioned cluster.
- VPC and subnet configuration.
- Internet gateway and routing.
- Security group rules for warehouse connectivity.

Infrastructure is defined as code to make resource configuration repeatable and easier to maintain.

### IAM and Security

The Redshift cluster uses an IAM role to access raw data in S3.

The role has:

- `s3:ListBucket` permission on the raw bucket.
- `s3:GetObject` permission on objects within the raw bucket.

AWS credentials and application secrets currently use environment-based configuration. Integration with AWS Secrets Manager is planned to centralise and improve secrets management.

---

## Observability with Elementary

Elementary is integrated into the dbt project to support data observability.

It provides visibility into:

- dbt test results.
- Model execution history.
- Data quality failures.
- Model health and monitoring information.

This supports the identification and investigation of data quality issues within the transformation layer.

---

## Documentation and Lineage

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

The lineage graph shows how data flows from raw warehouse sources through staging and downstream transformation models.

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

### 1. Clone the Repository

```bash
git clone https://github.com/Ritnoel/cdebite-data-platform.git
cd cdebite-data-platform
```

### 2. Set Up Python Dependencies

For the dbt project:

```bash
cd dbt/cdebite
uv sync
```

### 3. Configure Environment Variables

Configure the required environment variables locally using environment files that are excluded from version control.

Never commit passwords, access tokens, service account JSON files or other credentials to the repository.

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

The dbt profile uses environment variables to supply Redshift connection details.

AWS Secrets Manager integration is planned for runtime secrets retrieval.

### 4. Validate the dbt Connection

From the directory containing `dbt_project.yml`:

```bash
uv run dbt debug
```

### 5. Install dbt Packages

```bash
uv run dbt deps
```

### 6. Run Transformations

```bash
uv run dbt build
```

This runs the selected dbt models and their associated tests.

### 7. Check Source Freshness

```bash
uv run dbt source freshness
```

### 8. Generate Documentation

```bash
uv run dbt docs generate
uv run dbt docs serve
```

### Repository Layout

```text
cdebite-data-platform/
│
├── .github/
│   └── workflows/
│       └── ci-cd.yml
│
├── airflow/
│   ├── dags/
│   ├── Dockerfile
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
├── images/
│   ├── Architecture.png
│   └── lineage_graph.png
│
├── .gitignore
└── README.md
```

---

## Answering the Business Questions

The analytical models are designed to support the following business questions.

| Business Area | Business Question | Relevant Datasets |
|---|---|---|
| Order Performance | How many orders are placed, delivered or cancelled? | Orders |
| Revenue | How much revenue does each restaurant generate? | Orders, Restaurants |
| Customer Analytics | Who are the most active customers? | Users, Orders, App Events |
| Restaurant Performance | Which restaurants receive the most orders? | Restaurants, Orders, Order Items |
| Delivery Performance | What factors contribute to delivery delays? | Orders, Couriers, Driver GPS Pings |
| Courier Performance | How many deliveries does each courier complete? | Couriers, Orders, Courier Shifts and Incentives |
| Payment Analytics | What percentage of payment attempts succeed? | Orders, Payments |
| Marketing Performance | Which promotions generate the most orders? | Orders, Marketing Campaigns and Promos |
| Profitability | How do commissions, incentives, refunds and discounts affect order profitability? | Orders, Payments, Restaurant Commission Contracts, Courier Shifts and Incentives, Support Refunds and Disputes |

These questions guide the design of intermediate models and final marts.

---

## Design Decisions

| Decision | Reason |
|---|---|
| Amazon S3 as the raw storage layer | Provides centralised, durable object storage for datasets from multiple sources. |
| Parquet as the storage format | Columnar storage supports efficient analytical reads and is compatible with Redshift. |
| Separate raw and analytical schemas | Preserves original ingested data and separates it from transformed datasets. |
| dbt for transformations | Provides modular SQL models, reusable logic, testing and documentation. |
| Staging models remain close to source tables | Makes transformations traceable and avoids changing the original grain too early. |
| Explicit grain definition | Helps prevent duplicate records and incorrect aggregations during joins. |
| Terraform for AWS infrastructure | Keeps infrastructure configuration version-controlled and repeatable. |
| IAM role for Redshift S3 access | Allows Redshift to access S3 without embedding AWS access keys in SQL commands. |
| Docker for Airflow | Provides a consistent containerised orchestration environment. |
| AWS Secrets Manager | Provides a centralised approach to secrets management, planned for a future implementation. |
| GitHub Actions | Automates code quality checks and container image publishing. |

---

## CI/CD

GitHub Actions is used to automate parts of the development and delivery workflow.

The current workflow is triggered by pushes to the `main` branch and pull requests.

The workflow contains two jobs:

### 1. Lint

Ruff checks Python code in the ingestion and Airflow DAG directories.

```bash
ruff check ingestion airflow/dags
```

This helps maintain consistent Python code quality and catches formatting and linting issues before changes are delivered.

### 2. Build and Push Docker Image

After linting succeeds, the workflow builds the Airflow Docker image using the Dockerfile in the `airflow/` directory.

The image is intended to be published to Docker Hub for later use in deployment environments.

Docker Hub credentials are supplied through GitHub repository secrets rather than being hardcoded in the workflow.

The Docker publishing step is currently being validated.

---

## Status and Known Issues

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
- [x] Staging models and configurations.
- [x] Intermediate transformation models.
- [x] Analytical fact and dimension marts.
- [x] dbt data quality tests.
- [x] Source freshness configuration.
- [x] Elementary integration.
- [x] dbt documentation and lineage generation.
- [x] Dockerised Airflow environment.
- [x] dbt execution integrated into the `cdebite_dbt_dag`.
- [x] Successful execution of the dbt Airflow DAG.
- [x] Initial GitHub Actions CI/CD workflow.
- [x] Python linting through GitHub Actions.

### In Progress / Next Steps

- [ ] Complete Docker Hub authentication and image publishing through GitHub Actions.
- [ ] Add further automated validation for dbt and Airflow.
- [ ] Integrate AWS Secrets Manager for application and database credentials.
- [ ] Extend Airflow orchestration to cover the complete ingestion-to-warehouse workflow.
- [ ] Configure deployment of the container image to the AWS environment.
- [ ] Derive business insights from the analytical datasets.
- [ ] Finalise documentation and business reporting outputs.

### Known Data Quality Consideration

The driver GPS dataset contains duplicate `ping_id` values. A uniqueness test was removed for this identifier because the source data does not currently satisfy that uniqueness assumption.

This is a data quality consideration to revisit when defining the appropriate record grain and deduplication strategy.

---

**Project:** CDEBite Data Platform  
**Role:** Consulting Data Engineer  
**Domain:** Data Engineering | Food Delivery Analytics  
**Cloud Provider:** Amazon Web Services (AWS)  
**Technologies:** Python, SQL, pandas, Amazon S3, Amazon Redshift, dbt, Apache Airflow, Terraform, Docker, GitHub Actions, Elementary