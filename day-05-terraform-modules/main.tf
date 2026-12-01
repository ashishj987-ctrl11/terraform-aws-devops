provider "aws" {
  region = "us-east-2"
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
}

module "dev_webserver" {
  source        = "./modules/ec2_webserver"
  environment   = "dev"
  instance_type = "t3.micro"
  ami_id        = data.aws_ami.ubuntu.id
}

output "dev_server_ip" {
  value = module.dev_webserver.public_ip
}
