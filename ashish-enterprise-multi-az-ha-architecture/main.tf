terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  required_version = ">= 1.2.0"
}

provider "aws" {
  region = var.aws_region
}

module "vpc_network" {
  source       = "./modules/vpc_network"
  project_name = var.project_name
  vpc_cidr     = var.vpc_cidr
}

module "alb_compute" {
  source             = "./modules/alb_compute"
  project_name       = var.project_name
  vpc_id             = module.vpc_network.vpc_id
  public_subnet_ids  = module.vpc_network.public_subnet_ids
  private_subnet_ids = module.vpc_network.private_subnet_ids
  ami_id             = var.ami_id

  depends_on = [module.vpc_network]
}
