# CDEBite Data Platform

A multi-source data ingestion and analytics platform for an on-demand food delivery business.

## Project Overview

CDEBite is an on-demand food delivery platform headquartered in Lisbon, Portugal, operating across Lisbon, Porto, Braga, and Coimbra.

As the business grows, its data is distributed across multiple systems, including Supabase PostgreSQL, Amazon S3 and Google Sheets.

This project focuses on building a unified data platform to bring these disconnected data sources together, establish reliable data pipelines, and support business analytics.

The platform is being developed as part of a Data Engineering capstone project.

## Business Challenges

CDEBite currently faces several data-related challenges:

- **Order profitability:** Financial information such as payments, discounts, restaurant commissions, courier incentives and refunds is scattered across different systems.
- **Delivery performance:** Limited visibility into the factors contributing to delivery delays and cancellations.
- **Marketing performance:** Difficulty measuring promotional campaign effectiveness and customer conversion.
- **Data reliability:** Inconsistent formats, duplicate records, late-arriving data and manual spreadsheet updates create reporting discrepancies.

## Project Objectives

The goal is to build a data platform that will:

- Integrate data from multiple sources.
- Automate data extraction and ingestion.
- Store raw data centrally in Amazon S3.
- Orchestrate data pipelines using Apache Airflow.
- Transform and model data for analytical use.
- Implement data quality checks and monitoring.
- Support business reporting and decision-making.

## Data Sources

The project involves three main data sources.

### 1. Supabase PostgreSQL

Transactional data from the `cde_capstone_project` schema.

Tables include:

- Users
- Restaurants
- Orders
- Order_Items
- Payments
- Couriers

### 2. Amazon S3

Existing Parquet datasets containing:

- App_Events
- Driver_GPS_Pings

These datasets contain application interaction events and courier location information.

### 3. Google Sheets

Four operational and commercial spreadsheets:

- courier_shifts_incentives
- marketing_campaigns_promos
- restaurant_commission_contracts
- support_refunds_disputes

## Technology Stack

| Technology | Purpose |
|---|---|
| Python | Data extraction and ingestion |
| PostgreSQL / Supabase | Source database |
| Google Sheets API | Spreadsheet extraction |
| pandas | Data manipulation |
| Apache Parquet | Data storage format |
| Amazon S3 | Cloud object storage |
| boto3 | AWS integration |
| Terraform | Infrastructure provisioning |
| Docker | Containerisation |
| Apache Airflow | Pipeline orchestration |
| dbt | Planned data transformation and modelling |
| SQL | Data querying and modelling |
| Redshift | Data Warehouse |

---

**Project:** CDEBite Data Platform  
**Role:** Consulting Data Engineer  
**Domain:** Data Engineering | Food Delivery Analytics