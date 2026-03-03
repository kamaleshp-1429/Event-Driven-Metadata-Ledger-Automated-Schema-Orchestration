# Event-Driven Metadata Ledger & Automated Schema Orchestration

## Project Overview
This project implements a high-performance, cost-optimized data pipeline that bridges the gap between real-time object storage and analytical discovery layers. By combining AWS Lambda's event-driven compute with the persistent relational structure of Amazon RDS, the system maintains a "source of truth" ledger for all file activity. This metadata is then automatically indexed by AWS Glue, enabling seamless, schema-aware querying via Amazon Athena.

## Problem Statement
Standard data architectures often struggle with "visibility gaps". While S3 is an excellent storage medium, it does not natively track the relational history of file lifecycles (uploads, modifications, deletions) in a way that is easily queryable. Traditional batch-based crawlers often suffer from "snapshot blindness," missing files that exist only briefly between crawl cycles. Furthermore, manual management of data schemas for downstream analytics is a significant operational burden that slows down insight generation.

## System Architecture
The architecture follows a hybrid real-time/batch discovery pattern:

1.  **S3 Ingestion**: A file upload to a monitored S3 bucket triggers an S3 Event Notification [cite: 2026-01-23].
2.  **Lambda Processing**: An AWS Lambda function extracts metadata (e.g., `object_name`, `s3_location`, `uploaded_at`) and inserts a record into an RDS PostgreSQL database.
3.  **Relational Ledger**: RDS acts as the permanent ledger, preserving an audit trail of every file event, regardless of whether the file still exists in S3.
4.  **Glue Crawler**: An AWS Glue Crawler periodically scans the RDS table using a JDBC connection. It automatically detects schema changes and synchronizes the Glue Data Catalog.
5.  **Analytics Layer**: Services like Amazon Athena and QuickSight query the Data Catalog, providing users with a "virtual database" view of the S3 environment.



## Technical Specifications & Trade-offs

### 1. Cost Optimization (Lambda vs. Glue Streaming)
We prioritized Lambda for the ingestion layer to avoid the high "idle costs" of Glue Streaming. Lambda’s millisecond-based billing ensures we only pay for the exact volume of file events processed, making it the most cost-effective choice for event-driven logging.

### 2. Data Integrity (RDS-First Crawling)
By crawling the RDS ledger instead of the raw S3 bucket, we ensure that our data catalog includes application-specific metadata (like `id` and `mod_time`) that isn't present in the raw files. This prevents data loss from rapid S3 deletions and provides a more accurate view of system state.

### 3. Security & Networking
The RDS instance is locked within a private VPC. Connectivity was established using:
* **Security Group Self-Referencing Rules**: Allowing the Glue worker to communicate within its own group.
* **S3 Gateway Endpoints**: Allowing the VPC-bound Glue service to reach S3 without traversing the public internet.

### 4. Interoperability (MD5 Authentication)
To resolve "Authentication Type 10" errors common with modern PostgreSQL, we strategically downgraded the database user to MD5 encryption. This ensures compatibility with the AWS Glue JDBC drivers while maintaining security through strict VPC-level network isolation.

## Schema Reference
As of the last Crawler run, the primary metadata table (`postgres_public_s3_file_logs`) includes:
* `id`: Primary key
* `object_name`: S3 Key
* `s3_location`: Full S3 URI
* `uploaded_at`: Event timestamp
* `mod_time`: Last modified timestamp
* `mod_date`: Partition-friendly date