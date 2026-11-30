output "production_alb_url" {
  description = "Public DNS endpoint of the Application Load Balancer"
  value       = module.alb_compute.alb_endpoint
}

output "vpc_id" {
  description = "Provisioned Enterprise VPC ID"
  value       = module.vpc_network.vpc_id
}
