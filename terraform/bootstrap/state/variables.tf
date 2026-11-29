variable "oci_profile" {
  description = "OCI CLI configuration profile"
  type        = string
  default     = "TERRAFORM"
}

variable "region" {
  description = "OCI deployment region"
  type        = string
  default     = "eu-frankfurt-1"
}

variable "tenancy_ocid" {
  description = "OCI tenancy OCID"
  type        = string
}

variable "bucket_name" {
  description = "Terraform remote state bucket name"
  type        = string
  default     = "group107-terraform-state"
}

variable "project_name" {
  description = "Project name used for resource tagging"
  type        = string
  default     = "group107"
}
