variable "owner" {
  type = string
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
  validation {
    condition     = contains(["web", "php", "devops"], var.profile)
    error_message = "profile must be web, php or devops."
  }
}

variable "expires_at" {
  type = string
}

variable "instance_count" {
  type = number
  validation {
    condition     = contains([1, 2, 3], var.instance_count)
    error_message = "instance_count must be 1, 2 or 3."
  }
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "subnet_id" {
  type = string
}

variable "security_group_id" {
  type = string
}

variable "app_port" {
  type = number
}

variable "public_key" {
  type = string
}
