# Day 03: AWS S3 Bucket & Remote State Preparation

## Objective
Provision a versioned Amazon S3 bucket using Terraform to prepare for storing remote `.tfstate` files safely in team environments.

## IAM Permissions Configured
- Attached `AmazonS3FullAccess` policy to the `Terraform_EC2-Role` IAM role so Terraform can authenticate via EC2 Instance Metadata (IMDS) without hardcoded credentials.

## Resources Provisioned (`main.tf`)
1. **`aws_s3_bucket.terraform_state`**: Created a globally unique S3 bucket (`ashishj987-tf-state-2026`) in `us-east-2` with `force_destroy = true` for clean lab teardown.
2. **`aws_s3_bucket_versioning.state_versioning`**: Enabled bucket versioning so previous states can be recovered if a state file is ever corrupted or overwritten.

## Commands Executed
- `terraform init` — Initialized the AWS provider plugin.
- `terraform plan` — Verified execution plan (`2 to add, 0 to change, 0 to destroy`).
- `terraform apply` — Provisioned the S3 bucket and versioning configuration in AWS.
- `terraform destroy` — Cleaned up all lab resources after verification.
