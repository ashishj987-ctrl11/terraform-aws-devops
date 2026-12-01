# Day 5: Terraform Modules & Data Sources

## High-Level Concepts
* **Terraform Modules:** Reusable containers for multiple resources that are used together. Instead of duplicating EC2 and Security Group blocks for `dev`, `staging`, and `prod`, you write the logic once inside a child module and call it from a root module.
* **Root vs. Child Module:** The root module (`main.tf`) is your main working directory, while child modules (`modules/ec2_webserver`) accept inputs via `variables.tf`, create infrastructure in `main.tf`, and expose values via `outputs.tf`.
* **Data Sources (`data` blocks):** Dynamically query existing AWS data—such as fetching the latest official Ubuntu 22.04 AMI ID in `us-east-2` without hardcoding IDs.

---

## Commands Used & Why

### Terraform Commands

| Command | Purpose & Why It Is Used |
| :--- | :--- |
| `terraform init` | Initializes the directory, downloads the AWS provider plugin, and registers local child modules (`./modules/ec2_webserver`). |
| `terraform fmt -recursive` | Formats all `.tf` files across root and child module folders to match HashiCorp style standards. |
| `terraform validate` | Checks syntax, variable definitions, and module attribute references locally before contacting AWS. |
| `terraform plan` | Compares desired configuration against current AWS state and previews changes before execution. |
| `terraform apply -auto-approve` | Provisions the Security Group and EC2 instance in AWS and outputs the public IP automatically. |
| `terraform state list` | Displays all resources tracked in the state file (`module.dev_webserver.*`) to verify modular resource namespacing. |
| `terraform destroy -auto-approve` | Deletes all provisioned AWS infrastructure to prevent ongoing cloud costs. |

### Git & GitHub Commands

| Command | Purpose & Why It Is Used |
| :--- | :--- |
| `git status` | Checks which files are staged, modified, or untracked and ensures `.terraform/` and `*.tfstate` are excluded by `.gitignore`. |
| `git add day-05-terraform-modules/` | Stages the Day 5 folder, child module files, and `README.md` for commit. |
| `git commit -m "Day 5: Add reusable EC2 module and detailed README"` | Saves a descriptive commit snapshot in local Git history. |
| `git push origin main` | Pushes local commits to the `main` branch on GitHub. |
