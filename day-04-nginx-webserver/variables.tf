variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-2"
}

variable "ami_id" {
  description = "Ubuntu 24.04 AMI ID for us-east-2"
  type        = string
  default     = "ami-0ea3c35c5c3284d82"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t2.micro"
}
