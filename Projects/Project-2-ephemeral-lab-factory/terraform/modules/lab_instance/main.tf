terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

locals {
  lab_id = "${var.owner}-${var.environment}"
  tags = {
    Owner       = var.owner
    Environment = var.environment
    Profile     = var.profile
    ExpiresAt   = var.expires_at
  }
}

resource "aws_key_pair" "lab" {
  key_name   = "${local.lab_id}-key"
  public_key = var.public_key
  tags       = local.tags
}

resource "aws_instance" "lab" {
  for_each = toset([for i in range(var.instance_count) : tostring(i + 1)])

  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = var.subnet_id
  vpc_security_group_ids = [var.security_group_id]
  key_name               = aws_key_pair.lab.key_name
  tags                   = merge(local.tags, { Name = "${local.lab_id}-${each.key}" })

  root_block_device {
    tags = local.tags
  }

  metadata_options {
    http_tokens = "required"
  }

  lifecycle {
    ignore_changes = [ami]

    precondition {
      condition     = terraform.workspace == local.lab_id
      error_message = "Workspace and lab ID do not match."
    }

    precondition {
      condition     = timecmp(var.expires_at, plantimestamp()) > 0
      error_message = "expires_at must be in the future."
    }
  }
}
