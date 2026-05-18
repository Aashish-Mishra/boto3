# === FILE: main.tf ===
data "aws_ami" "ubuntu_22_04" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

data "aws_vpc" "default" {
  default = true
}

data "aws_subnet_ids" "private_subnets" {
  vpc_id = data.aws_vpc.default.id

  filter {
    name   = "map-public-ip-on-launch"
    values = ["false"]
  }
}

resource "aws_key_pair" "opsagent_key" {
  key_name   = "opsagent.pem"
  public_key = "PUBLIC_KEY_MATERIAL" # ⚠ MISSING: public key — replace PUBLIC_KEY_MATERIAL with your actual public key string for `opsagent.pem`
  tags = {
    Name        = "opsagent.pem"
    Environment = "prod"
    ManagedBy   = "terraform"
  }
}

resource "aws_security_group" "opsagent_sg" {
  name        = "opsagent-sg"
  description = "Security group for Opsagent-vm"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["10.0.2.7/32"]
    description = "SSH access from specific IP"
  }

  ingress {
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = ["10.0.6.23/32"]
    description = "PostgreSQL access from specific IP"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "Opsagent-vm-SG"
    Environment = "prod"
    ManagedBy   = "terraform"
  }
}

resource "aws_instance" "opsagent_vm" {
  ami                         = data.aws_ami.ubuntu_22_04.id
  instance_type               = "t3a.medium"
  key_name                    = aws_key_pair.opsagent_key.key_name
  vpc_security_group_ids      = [aws_security_group.opsagent_sg.id]
  subnet_id                   = tolist(data.aws_subnet_ids.private_subnets.ids)[0] # Select the first private subnet
  disable_api_termination     = true # Recommended for production environments

  root_block_device {
    volume_size = 100
    volume_type = "gp3"
    encrypted   = true
    tags = {
      Name        = "Opsagent-vm-Root"
      platform    = "DevOps"
      Environment = "prod"
      ManagedBy   = "terraform"
    }
  }

  ebs_block_device {
    device_name = "/dev/sdb" # Common device name for additional volumes
    volume_size = 50
    volume_type = "gp3"
    encrypted   = true
    tags = {
      Name        = "Opsagent-vm-Additional"
      platform    = "DevOps"
      Environment = "prod"
      ManagedBy   = "terraform"
    }
  }

  tags = {
    Name        = "Opsagent-vm"
    platform    = "DevOps"
    Environment = "prod"
    ManagedBy   = "terraform"
  }
}

# === FILE: backend.tf ===
terraform {
  backend "s3" {
    bucket         = "S3_BACKEND_BUCKET_NAME" # ⚠ MISSING: S3 backend bucket name — replace S3_BACKEND_BUCKET_NAME with your S3 bucket name for Terraform state
    key            = "prod/opsagent-vm/terraform.tfstate"
    region         = "S3_BACKEND_REGION"      # ⚠ MISSING: S3 backend region — replace S3_BACKEND_REGION with the AWS region for your S3 backend bucket
    encrypt        = true
    dynamodb_table = "terraform-lock-table" # Assuming a DynamoDB table for state locking exists
  }
}