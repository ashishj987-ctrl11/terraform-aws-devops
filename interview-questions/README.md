# Terraform Architecture & Senior DevOps Interview Guide

A comprehensive reference covering Terraform's internal architecture, remote state design, CI/CD execution workflows, and production-grade answers to 13 core DevOps and Cloud Engineer interview questions.

---

## High-Level Architecture & Core Concepts

### 1. How Terraform Works Under the Hood
Terraform is a **declarative** Infrastructure as Code (IaC) tool—you define *what* the desired end state should look like in HCL, and Terraform calculates *how* to reach it.

```text
+-------------------+       +---------------------------------------+       +---------------------+

|   HCL Code (.tf)  | ----> |            Terraform Core             | ----> |   Cloud Providers   |
| (Desired State)   |       |  - Builds Dependency Graph (DAG)      |       |  (AWS, Azure, GCP)  |
+-------------------+       |  - Compares Desired vs Current State  |       +---------------------+

                            |  - Generates Execution Plan           |                  |
+-------------------+       +---------------------------------------+                  |

| Remote State (S3) | <------------------------+---------------------------------------+
| + DynamoDB Lock   |                 (Reads/Writes Resource IDs & Metadata)
+-------------------+
```

* **Terraform Core:** Reads your `.tf` files and current state, builds a **Directed Acyclic Graph (DAG)** to determine which resources can be created in parallel and which depend on others, and calculates the diff.
* **Provider Plugins:** Separate binaries (e.g., `hashicorp/aws`) downloaded during `terraform init` that translate HCL blocks into actual cloud REST API calls.
* **State File (`terraform.tfstate`):** Acts as the mapping database between your HCL resource names (`aws_instance.web`) and real cloud resource IDs (`i-0abc12345`).

### 2. Production Remote State & CI/CD Architecture

```text
  Developer / CI Runner (GitHub Actions + OIDC)
         │
         ├── 1. Acquires Lock (LockID) ──> [ Amazon DynamoDB Table ]
         │
         ├── 2. Reads/Writes Encrypted ──> [ Amazon S3 State Bucket ]
         │      State (AES-256/KMS)          (Versioning + Public Access Blocked)
         │
         └── 3. Provisions Cloud Infra ──> [ AWS Target Accounts (Dev / Prod) ]
```

---

## Senior-Level Interview Questions & Answers (1–13)

### 1. What are the common problems or challenges with Terraform at scale?
* **State File Management & Configuration Drift:** If someone changes a security group or instance manually in the AWS Console, the real infrastructure drifts from `terraform.tfstate`, leading to unexpected overwrites on the next `apply`.
* **Concurrency & State Corruption:** Without state locking, two engineers or CI/CD pipelines running `terraform apply` simultaneously can overwrite each other's changes and corrupt the state file.
* **Plain-Text Secrets in State:** Sensitive attributes (RDS passwords, private keys, tokens) are stored in plain text inside `terraform.tfstate`, requiring strict encryption at rest and tight IAM access controls.
* **Large Monolithic Blast Radius:** Keeping an entire environment (VPC, EKS, RDS, IAM) in a single state file makes `terraform plan` slow and increases the risk that one error impacts unrelated production workloads.
* **Declarative Logic Complexity:** Managing complex loops, conditional resource creation, and cross-module dependencies requires careful structuring compared to general-purpose programming languages.

---

### 2. What are Modules in Terraform and how do you structure them?
A **module** is a self-contained, reusable package of `.tf` files that groups related resources into a single logical abstraction (similar to a function in programming).
* **Root vs. Child Modules:** The **root module** is the working directory where `terraform apply` runs. It calls **child modules** (local folders like `./modules/vpc` or versioned modules from the Terraform Registry) by passing inputs via `variables.tf` and consuming outputs via `outputs.tf`.
* **Why We Use Them:**
  * **DRY (Don't Repeat Yourself):** Eliminates duplicating hundreds of lines of resource definitions across environments.
  * **Security & Compliance Guardrails:** Enforces encryption, private networking, and mandatory cost-allocation tags by default.
  * **Safe Rollouts:** Teams pin module versions (`version = "~> 1.6"`) to test updates in `dev` before promoting to `prod`.

---

### 3. Tell me about your Terraform setup. Do you store the state file locally or in Git?
**"Neither—in production, we never store `terraform.tfstate` locally or commit it to Git."**
* **Why not locally?** Local state lives on one engineer's machine, breaking team collaboration and automated CI/CD deployments.
* **Why not in Git?** First, `.tfstate` contains sensitive metadata and secrets in plain text, creating a major security vulnerability if pushed to version control. Second, Git lacks real-time locking, so parallel pipeline runs would cause merge conflicts or overwrite state.
* **Our Production Setup:** We store `.tf` code in Git (with `.tfstate` and `.terraform/` excluded in `.gitignore`), run deployments through CI/CD using short-lived OIDC credentials, and store state remotely in an encrypted, versioned **Amazon S3 bucket** with state locking enabled.

---

### 4. How do you handle remote state storage and parallel execution? (S3 + DynamoDB / Native Lockfile)
To enable safe multi-engineer collaboration and CI/CD automation, we configure an **`s3` remote backend**:
* **Amazon S3 (Storage & Recovery):** Stores `terraform.tfstate` with **KMS/AES-256 encryption** at rest, **Bucket Versioning** so we can restore a previous state snapshot if needed, and **Public Access Blocks** enabled.
* **State Locking (Preventing Parallel Conflicts):** During parallel execution, only one process can safely modify infrastructure at a time.
  * **DynamoDB Locking:** Terraform writes a lock entry (`LockID`) into a **DynamoDB** table when `plan` or `apply` starts and removes it upon completion. Any concurrent `apply` sees the active lock and fails immediately instead of corrupting state.
  * *(Modern Note: Terraform v1.10+ also supports native S3 lockfiles via `use_lockfile = true`, eliminating the separate DynamoDB table requirement.)*

---

### 5. How do you detect and fix Configuration Drift (manual changes in AWS Console)?
Configuration drift happens when someone modifies a Terraform-managed resource directly in the AWS Console or CLI.
1. **Detect Drift:** Run `terraform plan -refresh-only` (or scheduled drift-detection jobs in CI/CD) to compare real AWS infrastructure against `terraform.tfstate` without modifying anything.
2. **Remediate Option A (Revert to Code):** Run `terraform apply` so Terraform overwrites the unauthorized manual change and restores the desired state defined in Git.
3. **Remediate Option B (Adopt Manual Change):** If the manual change was an emergency production hotfix we want to keep, update the `.tf` code to match the live configuration, then run `terraform plan -refresh-only` and `terraform apply` to sync the state cleanly.

---

### 6. What is the difference between `count` and `for_each`, and when do you use each?
* **`count`:** Creates resources based on a simple integer (`count = 3`) and indexes them by list position (`aws_subnet.public[0]`, `aws_subnet.public[1]`, `aws_subnet.public[2]`).
  * **The Trap:** If you pass a list of 3 items and delete the **first** item (`index 0`), Terraform shifts the remaining items down and **destroys and recreates** all subsequent resources.
* **`for_each`:** Iterates over a **map** or **set of strings** and indexes resources by meaningful keys (`aws_subnet.public["us-east-1a"]`).
  * **Best Practice:** Always prefer `for_each` for collections of distinct resources (subnets, IAM users, S3 buckets) because removing one key only destroys that specific resource without touching the others. Use `count` only for simple boolean toggles (`count = var.create_nat_gateway ? 1 : 0`).

---

### 7. Terraform Workspaces vs. Directory-Based Environment Separation—which do you prefer in production?
* **Terraform Workspaces (`terraform workspace new dev`):** Allow multiple state files to share the exact same `.tf` configuration directory. Best suited for ephemeral feature-branch testing where `dev` and `staging` are identical except for sizing variables.
* **Directory-Based Separation (`envs/dev/`, `envs/prod/`):** Gives each environment its own isolated backend config, state file, and explicit variable definitions.
* **Production Choice:** For production systems, **directory-based separation** is safer because `dev` and `prod` often differ architecturally (e.g., Multi-AZ RDS and WAF in `prod` vs. single-AZ in `dev`), and physical folder separation reduces the human risk of accidentally running `terraform destroy` against the wrong workspace.

---

### 8. How do you design a secure CI/CD pipeline for Terraform?
1. **Pull Request (PR) Checks:** On every PR, CI runs `terraform fmt -check`, `terraform validate`, static security scanning (**Checkov** or **tfsec**), and `terraform plan`, posting the plan output directly as a PR comment for peer review.
2. **Keyless Authentication (OIDC):** Instead of storing long-lived `AWS_ACCESS_KEY_ID` secrets in GitHub/GitLab, we configure **OpenID Connect (OIDC)** so the CI runner assumes a scoped IAM Role dynamically per run.
3. **Controlled Apply on Merge:** Only after PR approval and merge to `main` does the pipeline execute `terraform apply` using the saved plan artifact (`tfplan`), ensuring exactly what was reviewed is what gets deployed.

---

### 9. How do you bring existing manually created AWS resources under Terraform management?

We use **`terraform import`** or declarative **`import` blocks** (introduced in Terraform v1.5+):
1. Define an `import` block in your `.tf` file pointing to the live AWS resource ID (`to = aws_s3_bucket.legacy_logs` and `id = "company-prod-legacy-logs"`).
2. Run `terraform plan -generate-config-out=generated.tf` to auto-generate the matching HCL resource block, review and clean up the generated attributes, and run `terraform apply`.
3. Verify `terraform plan` shows **0 changes** before making further modifications.

---

### 10. How do you prevent accidental deletion or achieve zero-downtime replacement of critical resources?
We use Terraform **`lifecycle` meta-arguments** inside resource blocks:
* **`prevent_destroy = true`:** Blocks Terraform from destroying stateful resources like production RDS databases or S3 buckets—any `destroy` plan fails immediately.
* **`create_before_destroy = true`:** Forces Terraform to create the replacement resource (such as a new Launch Template or Security Group) *before* destroying the old one, preventing service downtime.
* **`ignore_changes = [tags, desired_capacity]`:** Prevents Terraform from reverting attributes managed dynamically outside Terraform (such as Auto Scaling Group instance counts).
* **Replacing an Unhealthy Resource:** Instead of the deprecated `terraform taint` command, we use `terraform apply -replace="aws_instance.web"` to cleanly recreate a single broken resource.

---

### 11. How do you manage multi-account or multi-region AWS deployments in Terraform?
* **Multi-Region (`alias`):** Define multiple `provider "aws"` blocks with `alias` attributes (e.g., `alias = "dr"` in `us-west-2`) and pass them explicitly into resources or modules via `providers = { aws.dr = aws.dr }`.
* **Multi-Account (`assume_role`):** Maintain a central CI/CD runner or Hub account that authenticates once via OIDC, then uses `assume_role` blocks inside each environment's provider configuration to deploy securely into isolated `dev`, `staging`, and `prod` AWS accounts without managing separate static credentials.

---

### 12. What are `dynamic` blocks and when do you use explicit `depends_on`?
* **`dynamic` Blocks:** Generate repeated nested configuration blocks inside a resource (such as multiple `ingress` rules inside an `aws_security_group`) from a list or map variable instead of hardcoding duplicate blocks.
* **Implicit vs. Explicit Dependencies (`depends_on`):** Terraform automatically builds its dependency graph when one resource references an attribute of another (e.g., `vpc_id = aws_vpc.main.id`). We only add `depends_on` when there is a **hidden dependency** that Terraform cannot infer from attributes—such as an EC2 instance needing an IAM Role Policy Attachment to propagate before its `user_data` script calls S3.

---

### 13. What are the core Terraform Best Practices you enforce across a team?
1. **Split State by Blast Radius:** Separate foundational layers (Networking/VPC, IAM) from application layers (EKS, ECS, RDS) so changes in one layer never risk another.
2. **Pin Versions Everywhere:** Lock `required_version`, provider versions (`~> 5.0`), and module versions to guarantee reproducible builds.
3. **Never Hardcode Secrets:** Fetch runtime secrets from **AWS Secrets Manager** or **SSM Parameter Store** rather than passing raw passwords in `.tfvars`.
4. **Enforce Policy-as-Code & Security Scans:** Gate PR merges with `tfsec` or `Checkov` to catch unencrypted storage, `0.0.0.0/0` SSH rules, and overly permissive IAM policies before deployment.
5. **Strict `.gitignore` Hygiene:** Always ignore `.terraform/`, `*.tfstate`, `*.tfstate.backup`, and sensitive `*.tfvars` files.

