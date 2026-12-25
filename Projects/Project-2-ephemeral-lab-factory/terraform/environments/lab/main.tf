terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}

locals {
  lab_id = "${var.owner}-${var.environment}"
}

provider "aws" {
  region = var.region
  default_tags {
    tags = {
      Owner       = var.owner
      Environment = var.environment
      Profile     = var.profile
      ExpiresAt   = var.expires_at
    }
  }
}

module "network" {
  source       = "../../modules/network"
  name         = local.lab_id
  profile      = var.profile
  admin_cidrs  = var.admin_cidrs
  client_cidrs = var.client_cidrs
}

module "lab_instance" {
  source            = "../../modules/lab_instance"
  owner             = var.owner
  environment       = var.environment
  profile           = var.profile
  expires_at        = var.expires_at
  instance_count    = var.instance_count
  subnet_id         = module.network.subnet_id
  security_group_id = module.network.security_group_id
  app_port          = module.network.app_port
  public_key        = file(pathexpand("~/.ssh/project2_lab.pub"))
}
