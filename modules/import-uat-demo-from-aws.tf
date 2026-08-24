terraform {
  required_version = ">= 1.6.0"
  required_providers { aws = { source = "hashicorp/aws", version = ">= 5.31.0, < 6.0.0" } }
}

provider "aws" { region = "ap-south-1" }

# Shared dependency referenced by ID (not managed by this stack)
data "aws_vpc" "uat_vpc" {
  id = "vpc-0d629f69b16bba540"
}
# Shared dependency referenced by ID (not managed by this stack)
data "aws_subnet" "uat_private_subnet_2" {
  id = "subnet-0dc1904b93b83b721"
}

resource "aws_instance" "demo" {
  ami = "ami-0ac7b260cf76d8865"
  associate_public_ip_address = false
  availability_zone = "ap-south-1b"
  disable_api_stop = false
  disable_api_termination = false
  ebs_optimized = true
  get_password_data = false
  hibernation = false
  instance_initiated_shutdown_behavior = "stop"
  instance_type = "t3.micro"
  ipv6_address_count = 0
  key_name = "opsagent"
  monitoring = false
  placement_partition_number = 0
  source_dest_check = true
  subnet_id = data.aws_subnet.uat_private_subnet_2.id
  tenancy = "default"
  vpc_security_group_ids = [aws_security_group.group_03542031.id]
  tags = {
    "ManagedBy" = "CloudEntail"
    "Name" = "demo"
  }
}

resource "aws_security_group" "group_03542031" {
  description = "demo"
  name = "demo"
  vpc_id = data.aws_vpc.uat_vpc.id
  tags = {
    "ManagedBy" = "CloudEntail"
  }
}

# Import blocks: adopt existing resources into state (no re-create)
import {
  to = aws_instance.demo
  id = "i-052b1351ef1ff4ea9"
}
import {
  to = aws_security_group.group_03542031
  id = "sg-03542031fcf3e5243"
}
