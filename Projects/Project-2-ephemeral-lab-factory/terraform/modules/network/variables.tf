variable "name" {
  description = "Unique lab ID, for example team-03-dev"
  type        = string
}

variable "profile" {
  type = string
  validation {
    condition     = contains(["web", "php", "devops"], var.profile)
    error_message = "profile must be web, php or devops."
  }
}

variable "vpc_cidr" {
  type    = string
  default = "10.20.0.0/16"
}

variable "subnet_cidr" {
  type    = string
  default = "10.20.1.0/24"
}

variable "admin_cidrs" {
  description = "Networks allowed to use SSH"
  type        = list(string)
  validation {
    condition     = length(var.admin_cidrs) > 0 && !contains(var.admin_cidrs, "0.0.0.0/0")
    error_message = "Give at least one admin CIDR; 0.0.0.0/0 is not allowed."
  }
}

variable "client_cidrs" {
  description = "Networks allowed to open the landing page"
  type        = list(string)
  validation {
    condition     = length(var.client_cidrs) > 0 && !contains(var.client_cidrs, "0.0.0.0/0")
    error_message = "Give at least one client CIDR; 0.0.0.0/0 is not allowed."
  }
}
