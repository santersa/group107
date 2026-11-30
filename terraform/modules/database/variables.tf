variable "compartment_id" {
  type = string
}

variable "project_name" {
  type    = string
  default = "group107"
}

variable "environment" {
  type = string
}

variable "database_subnet_id" {
  type = string
}

variable "database_nsg_id" {
  type = string
}

variable "db_name" {
  type = string
}

variable "admin_password" {
  type      = string
  sensitive = true
}

variable "compute_count" {
  type    = number
  default = 2
}

variable "storage_size_gb" {
  type    = number
  default = 20
}

variable "is_auto_scaling_enabled" {
  type    = bool
  default = false
}

variable "is_auto_scaling_for_storage_enabled" {
  type    = bool
  default = false
}
