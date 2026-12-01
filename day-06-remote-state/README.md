# Day 6: Terraform Remote State with AWS S3 & DynamoDB Locking

## High-Level Concepts
* **Local vs. Remote State:** By default, Terraform writes `terraform.tfstate` locally. Storing state remotely in **Amazon S3** provides a durable, shared source of truth for teams and CI/CD pipelines.
* **State Locking (`dynamodb_table` / `use_lockfile`):** Prevents concurrent `terraform apply` runs from corrupting the state file. *(Note: Terraform 1.10+ also supports native S3 lockfiles via `use_lockfile = true` alongside legacy DynamoDB locking.)*
* **S3 Security Hardening:** Enables bucket versioning for recovery, AES-256 server-side encryption at rest, and public access blocks.
* **Two-Phase Bootstrap Pattern:** `bootstrap-backend/` creates the S3 bucket and DynamoDB table using local state first, and `app-using-s3-backend/` connects to them via `backend "s3"`.

## Commands Used & Why

| Command | Purpose & Why It Is Used |
| :--- | :--- |
| `aws sts get-caller-identity` | Verifies active IAM credentials and retrieves the 12-digit AWS Account ID for unique S3 bucket naming. |
| `terraform init` / `terraform init -reconfigure` | Initializes the local backend (Phase 1) and connects the remote `s3` backend (Phase 2). |
| `terraform apply -auto-approve` | Provisions the S3 bucket, versioning, encryption, public access blocks, DynamoDB lock table, and SSM test parameter. |
| `aws s3 ls s3://650126343029-terraform-states/dev/` | Confirms `terraform.tfstate` was stored remotely inside S3 rather than on local disk. |
| `terraform destroy -auto-approve` | Tears down resources in reverse order (app first, S3/DynamoDB backend second) to prevent billing. |
