# Enterprise Multi-AZ High Availability Cloud Architecture (Terraform)

* **Architect & Author:** Ashish (`ashishj987-ctrl11`)
* **Cloud Provider & Region:** Amazon Web Services (`us-east-2` — Ohio)
* **IaC Engine:** Terraform (`>= 1.2.0`, `hashicorp/aws ~> 5.0`)
* **Verified Live ALB Endpoint (Lab Run):** `http://amazonaws.com` *(Decommissioned post-verification via `terraform destroy`)*
* **Architectural Pattern:** Multi-AZ Public/Private Network Segmentation with NAT Gateway & Layer-7 Application Load Balancing

---

## 1. Executive Summary & Architectural Thesis
Modern cloud-native applications require **fault tolerance**, **horizontal scalability**, and **defense-in-depth network isolation**. Exposing compute instances directly to the public internet introduces unnecessary attack surfaces, while deploying within a single Availability Zone (AZ) creates a single point of failure.

This project implements a **modular, production-grade Multi-AZ AWS architecture** entirely as code:
1. **Network Segmentation (`modules/vpc_network`):** Isolates public ingress components (ALB, NAT Gateway) in Public Subnets (`10.0.1.0/24`, `10.0.2.0/24`) from backend compute workloads in Private Subnets (`10.0.11.0/24`, `10.0.12.0/24`) with zero public IP assignments.
2. **Controlled Egress via NAT Gateway:** Enables private EC2 nodes to fetch OS security patches and Nginx packages (`apt-get`) over IPv4 without permitting unsolicited inbound internet connections.
3. **Explicit Module Dependency Ordering (`depends_on`):** Eliminates boot-time race conditions by ensuring the NAT Gateway and private route table associations are fully provisioned before private EC2 nodes execute `user_data` package installations.
4. **Layer-7 Load Distribution (`modules/alb_compute`):** Terminates external HTTP traffic at an internet-facing Application Load Balancer (`aws_lb`) across `us-east-2a` and `us-east-2b`, performing continuous health checks before forwarding requests to private target nodes.

---

## 2. Detailed System Architecture Diagram

```text
                        [ External Internet Clients ]
                                 (HTTP :80)
                                      |
                                      v
                    +-----------------------------------+

                    |    AWS Internet Gateway (IGW)     |
                    +-----------------------------------+
                                      |
     +--------------------------------+--------------------------------+

     |                    Custom VPC (10.0.0.0/16)                     |
     |                                                                 |
     |  ======================== PUBLIC TIER ========================  |
     |  |  Public Route Table: 0.0.0.0/0 -> Internet Gateway (IGW)  |  |
     |  |                                                           |  |
     |  |  +------------------------+   +------------------------+  |  |
     |  |  | Public Subnet AZ-1     |   | Public Subnet AZ-2     |  |  |
     |  |  | 10.0.1.0/24 (us-east-2a)|  | 10.0.2.0/24 (us-east-2b)|  |  |
     |  |  |                        |   |                        |  |  |
     |  |  | [ Elastic IP + NAT GW ]|   |                        |  |  |
     |  |  +-----------+------------+   +------------------------+  |  |
     |  |              |                         ^                  |  |
     |  |              |      +------------------+                  |  |
     |  |              |      |                                     |  |
     |  |              |  +---+----------------------------------+  |  |
     |  |              |  |  Application Load Balancer (ALB)     |  |  |
     |  |              |  |  Security Group: alb-sg (Port 80)    |  |  |
     |  |              |  +---+------------------------------+---+  |  |
     |  ===============|======|==============================|=======  |
     |                 |      | (ALB -> Private SG :80)      |         |
     |                 |      v                              v         |
     |  ===============|======|==============================|=======  |
     |  |              |      |       PRIVATE TIER           |      |  |
     |  |  Private Route Table: 0.0.0.0/0 -> NAT Gateway     |      |  |
     |  |              |                                     |      |  |
     |  |  +-----------+------------+   +--------------------+---+  |  |
     |  |  | Private Subnet AZ-1    |   | Private Subnet AZ-2    |  |  |
     |  |  | 10.0.11.0/24           |   | 10.0.12.0/24           |  |  |
     |  |  |                        |   |                        |  |  |
     |  |  | +--------------------+ |   | +--------------------+ |  |  |
     |  |  | | EC2 Web Node 1     | |   | | EC2 Web Node 2     | |  |  |
     |  |  | | (No Public IP)     | |   | | (No Public IP)     | |  |  |
     |  |  | | SG: private-web-sg | |   | | SG: private-web-sg | |  |  |
     |  |  | | Nginx + cloud-init | |   | | Nginx + cloud-init | |  |  |
     |  |  | +--------------------+ |   | +--------------------+ |  |  |
     |  |  +------------------------+   +------------------------+  |  |
     |  =============================================================  |
     +-----------------------------------------------------------------+
```

---

## 3. End-to-End Packet & Traffic Flow Analysis
1. **Inbound Client Request Flow:**
   `User Browser` -> `ALB DNS Endpoint (:80)` -> `Internet Gateway` -> `Public Subnet (alb-sg)` -> `ALB Listener (:80)` -> `Target Group Health Check` -> `Private Subnet (private-web-sg :80)` -> `Nginx Node 1 or Node 2`.
2. **Outbound Package Update Flow (Bootstrap):**
   `Private EC2 Node` -> `Private Route Table (0.0.0.0/0)` -> `NAT Gateway (Public Subnet AZ-1)` -> `Elastic IP` -> `Internet Gateway` -> `Ubuntu APT Repositories`.

---

## 4. Security & Zero-Trust Matrix

| Security Layer | Resource | Inbound Rule (`Ingress`) | Outbound Rule (`Egress`) | Security Purpose |
| :--- | :--- | :--- | :--- | :--- |
| **Edge Perimeter** | `alb-sg` | `TCP 80` from `0.0.0.0/0` | `All Traffic` (`0.0.0.0/0`) | Accepts public HTTP user requests only |
| **Compute Isolation** | `private-web-sg` | `TCP 80` from `alb-sg` ID only | `All Traffic` (`0.0.0.0/0`) | Blocks all direct internet/SSH access to EC2 |
| **Subnet Routing** | `private-rt` | Local VPC (`10.0.0.0/16`) | `0.0.0.0/0` via `nat_gw` | Prevents unsolicited inbound connections |
| **IAM Auth** | `Terraform_EC2-Role` | Temporary STS Instance Profile | AWS EC2/VPC/ELB APIs | Eliminates hardcoded AWS access keys |

---

## 5. Modular Repository Structure
```text
ashish-enterprise-multi-az-ha-architecture/
├── main.tf                         # Root module orchestrating VPC & ALB-Compute modules
├── variables.tf                    # Parameterized region, CIDR, AMI, and project naming
├── outputs.tf                      # Exports production ALB DNS URL and VPC ID
├── README.md                       # Architectural thesis, diagrams, and security matrix
└── modules/
    ├── vpc_network/                # Custom VPC, 4 Subnets (2 Pub/2 Priv), IGW, NAT GW, RTs
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    └── alb_compute/                # ALB, Target Group, Listener, 2x Private EC2 Nginx, SGs
        ├── main.tf
        ├── variables.tf
        └── outputs.tf
```

---

## 6. Official Documentation References
* [Terraform Module Composition Best Practices](https://hashicorp.com)
* [AWS VPC Public & Private Subnets with NAT Gateway](https://amazon.com)
* [Terraform AWS Application Load Balancer (`aws_lb`)](https://terraform.io)
