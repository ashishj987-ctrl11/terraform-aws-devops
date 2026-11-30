# Day 04: Automated Nginx Web Server on AWS EC2

## Deployment Summary
* **Author:** Ashish (`ashishj987-ctrl11`)
* **Deployed Endpoint:** `http://3.141.17.48` *(Note: Public IP was dynamically assigned during `terraform apply` and later decommissioned via `terraform destroy` to preserve AWS Free-Tier credits)*
* **AWS Region:** `us-east-2` (US East - Ohio)
* **Instance Type:** `t2.micro` (Ubuntu Linux)
* **Authentication:** Keyless EC2 IAM Role (`Terraform_EC2-Role`)

---

## What Was Built
1. **Dynamic Firewall (`aws_security_group`):** Created a security group allowing inbound **HTTP (Port 80)** from `0.0.0.0/0` for public web access, **SSH (Port 22)** for administration, and unrestricted outbound traffic (`egress`) so the server can download OS packages.
2. **Automated Web Server (`aws_instance` + `user_data`):** Provisioned an Ubuntu EC2 instance linked to the security group and automated Nginx installation, branding customization, and systemd service startup on first boot.
3. **Live Endpoint Output (`outputs.tf`):** Exported the dynamic public IP address formatted as a clickable `http://` URL upon completion.

---

## Core Terraform & AWS Concepts Explained
* **Infrastructure as Code (IaC):** Defining cloud servers and network rules in declarative `.tf` configuration files so environments can be created, versioned, and destroyed reproducibly.
* **Security Group (`aws_security_group`):** A virtual stateful firewall controlling inbound (`ingress`) and outbound (`egress`) network traffic at the EC2 instance level.
* **EC2 User Data (`user_data`):** A bootstrap shell script executed once by `cloud-init` during the instance's initial launch to install `nginx`, customize `/var/www/html/index*.html`, and enable the web service automatically.
* **Implicit Dependency:** Referencing `aws_security_group.web_sg.id` inside `aws_instance.nginx_server` tells Terraform to create the firewall before launching the server, and delete the server before removing the firewall.
* **Input Variables (`variables.tf`) & Outputs (`outputs.tf`):** Separating configurable parameters (region, AMI ID, instance size) from resource logic while exposing runtime values (public IP URL) after deployment.
* **IAM Instance Profile (`Terraform_EC2-Role`):** Granting temporary AWS API permissions directly to the controller EC2 instance without hardcoding sensitive access keys in code.

---

## Project Files
* **`variables.tf`** — Declares `aws_region`, `ami_id`, and `instance_type`.
* **`main.tf`** — Configures the AWS provider, Security Group rules, and EC2 Nginx instance with `user_data`.
* **`outputs.tf`** — Prints `website_url` (`http://<public_ip>`) after `terraform apply`.

---

## Execution Workflow
```bash
terraform init                  # Download AWS provider plugins
terraform plan                  # Preview infrastructure changes
terraform apply -auto-approve   # Provision Security Group & Nginx EC2 server
terraform destroy -auto-approve # Tear down lab resources after verification
```

---

## Official References
* [Terraform AWS Provider Documentation](https://terraform.io)
* [Terraform Resource: `aws_instance`](https://terraform.io/resources/instance)
* [Terraform Resource: `aws_security_group`](https://terraform.io/resources/security_group)
* [AWS EC2 User Data Documentation](https://amazon.com)
