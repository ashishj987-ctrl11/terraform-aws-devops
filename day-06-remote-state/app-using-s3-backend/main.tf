terraform {
  backend "s3" {
    bucket         = "650126343029-terraform-states"
    key            = "dev/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "terraform-lock"
  }
}

provider "aws" {
  region = "us-east-1"
}

resource "aws_ssm_parameter" "demo" {
  name  = "/terraform-lab/day-06/message"
  type  = "String"
  value = "State is stored in S3 and locked via DynamoDB!"
}
