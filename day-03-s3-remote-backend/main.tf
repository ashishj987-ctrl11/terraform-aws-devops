provider "aws" {
  region = "us-east-2"
}

resource "aws_s3_bucket" "terraform_state" {
  bucket        = "ashishj987-tf-state-2026"
  force_destroy = true

  tags = {
    Name        = "Terraform-Remote-State"
    Environment = "DevOps-Lab"
  }
}

resource "aws_s3_bucket_versioning" "state_versioning" {
  bucket = aws_s3_bucket.terraform_state.id

  versioning_configuration {
    status = "Enabled"
  }
}
