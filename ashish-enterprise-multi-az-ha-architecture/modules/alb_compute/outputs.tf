output "alb_endpoint" {
  value = "http://${aws_lb.public_alb.dns_name}"
}
