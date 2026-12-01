
---

### 9. How do you recover if a Terraform state lock gets stuck or state gets corrupted?
* **Stuck State Lock:** If a CI runner crashes mid-apply and leaves a stale lock entry in DynamoDB, verify no other pipeline is actively running, copy the **Lock ID** from the error output, and release it manually:
  ```bash
  terraform force-unlock <LOCK_ID>
  ```
* **Corrupted State File:** Because **S3 Versioning** is enabled on our state bucket, we go to the S3 bucket in AWS, locate the previous healthy version of `terraform.tfstate`, and restore it (or download it and push it via `terraform state push`).

---

### 10. How do you bring existing manually created AWS resources under Terraform management?
We use **`terraform import`** or declarative **`import` blocks** (introduced in Terraform v1.5+):
1. Define the `import` block in HCL pointing to the live AWS resource ID:
   ```hcl
   import {
     to = aws_s3_bucket.legacy_logs
     id = "company-prod-legacy-logs"
   }
   ```
2. Run `terraform plan -generate-config-out=generated.tf` to auto-generate the matching HCL resource block, review/clean up the generated attributes, and run `terraform apply`.
3. Verify `terraform plan` shows **0 changes** before making further modifications.

---

### 11. How do you prevent accidental deletion or achieve zero-downtime replacement of critical resources?
We use Terraform **`lifecycle` meta-arguments** inside resource blocks:
* **`prevent_destroy = true`:** Blocks Terraform from destroying stateful resources like production RDS databases or S3 buckets—any `destroy` plan fails immediately.
* **`create_before_destroy = true`:** Forces Terraform to create the replacement resource (such as a new Launch Template or Security Group) *before* destroying the old one, preventing service downtime.
* **`ignore_changes = [tags, desired_capacity]`:** Prevents Terraform from reverting attributes managed dynamically outside Terraform (such as Auto Scaling Group instance counts).
* **Replacing an Unhealthy Resource:** Instead of the deprecated `terraform taint` command, we use `terraform apply -replace="aws_instance.web"` to cleanly recreate a single broken resource.

---

### 12. How do you manage multi-account or multi-region AWS deployments in Terraform?
* **Multi-Region (`alias`):** Define multiple `provider "aws"` blocks with `alias` attributes (e.g., `alias = "dr"` in `us-west-2`) and pass them explicitly into resources or modules via `providers = { aws.dr = aws.dr }`.
* **Multi-Account (`assume_role`):** Maintain a central CI/CD runner or Hub account that authenticates once via OIDC, then uses `assume_role` blocks inside each environment's provider configuration to deploy securely into isolated `dev`, `staging`, and `prod` AWS accounts without managing separate static credentials.

---

### 13. What are `dynamic` blocks and when do you use explicit `depends_on`?
* **`dynamic` Blocks:** Generate repeated nested configuration blocks inside a resource (such as multiple `ingress` rules inside an `aws_security_group`) from a list or map variable instead of hardcoding duplicate blocks.
* **Implicit vs. Explicit Dependencies (`depends_on`):** Terraform automatically builds its dependency graph when one resource references an attribute of another (e.g., `vpc_id = aws_vpc.main.id`). We only add `depends_on` when there is a **hidden dependency** that Terraform cannot infer from attributes—such as an EC2 instance needing an IAM Role Policy Attachment to propagate before its `user_data` script calls S3.

---

### 14. What are the core Terraform Best Practices you enforce across a team?
1. **Split State by Blast Radius:** Separate foundational layers (Networking/VPC, IAM) from application layers (EKS, ECS, RDS) so changes in one layer never risk another.
2. **Pin Versions Everywhere:** Lock `required_version`, provider versions (`~> 5.0`), and module versions to guarantee reproducible builds.
3. **Never Hardcode Secrets:** Fetch runtime secrets from **AWS Secrets Manager** or **SSM Parameter Store** rather than passing raw passwords in `.tfvars`.
4. **Enforce Policy-as-Code & Security Scans:** Gate PR merges with `tfsec` or `Checkov` to catch unencrypted storage, `0.0.0.0/0` SSH rules, and overly permissive IAM policies before deployment.
5. **Strict `.gitignore` Hygiene:** Always ignore `.terraform/`, `*.tfstate`, `*.tfstate.backup`, and sensitive `*.tfvars` files.
