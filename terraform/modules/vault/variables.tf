variable "compartment_id" {
  description = "OCI compartment OCID"
  type        = string
}

variable "project_name" {
  description = "Project name"
  type        = string
  default     = "group107"
}

variable "environment" {
  description = "Deployment environment"
  type        = string
}
