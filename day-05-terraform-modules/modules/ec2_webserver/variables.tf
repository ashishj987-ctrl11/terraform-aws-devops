variable "instance_type" {
  description = "EC2 instance size"
  type        = string
  default     = "t3.micro"
}

variable "environment" {
  description = "Environment tag"
  type        = string
}

variable "ami_id" {
  description = "Amazon Machine Image ID"
  type        = string
}
