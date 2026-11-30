
# devops-ashish-project-30

## Overview
Infrastructure as Code (IaC) project built by **Ashish** (`ashishj987-ctrl11`) using Terraform on AWS (`us-east-2`).

## Core Concepts Implemented
* **Provider Version Pinning (`required_providers`):** Pins `hashicorp/aws` (`~> 5.0`) and enforces `required_version >= 1.2.0` for consistent builds.
* **AWS EC2 Provisioning (`aws_instance`):** Provisions an Ubuntu `t2.micro` instance tagged **`devops-ashish-project-30`** under owner **Ashish**.
* **Keyless IAM Authentication:** Uses the attached EC2 IAM Role (`Terraform_EC2-Role`) rather than hardcoded credentials.

## Execution Workflow

- **2026-11-30 20:25:15 UTC — [devops-ashish-project-30](./devops-ashish-project-30):** Built, verified, and documented `devops-ashish-project-30` on AWS EC2 using Terraform.
