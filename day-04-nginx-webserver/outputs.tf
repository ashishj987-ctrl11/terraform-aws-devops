output "website_url" {
  description = "Live URL of your Terraform Nginx web server"
  value       = "http://${aws_instance.nginx_server.public_ip}"
}
