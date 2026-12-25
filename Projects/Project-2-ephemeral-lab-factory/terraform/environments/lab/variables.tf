variable "region" {
  type    = string
  default = "ap-south-1"
}

variable "owner" {
  type = string
  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.owner))
    error_message = "owner: use small letters, numbers and hyphens only."
  }
}

variable "environment" {
  type = string
  validation {
    condition     = contains(["dev", "test", "demo"], var.environment)
    error_message = "environment must be dev, test or demo."
  }
}

variable "profile" {
  type = string
}

variable "expires_at" {
  type = string
  validation {
    condition     = can(regex("^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}Z$", var.expires_at))
    error_message = "expires_at must be UTC, like 2027-01-10T12:00:00Z."
  }
}

variable "admin_cidrs" {
  type = list(string)
}

variable "client_cidrs" {
  type = list(string)
}

variable "instance_count" {
  type    = number
  default = 1
}
