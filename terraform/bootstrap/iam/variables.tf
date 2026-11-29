variable "tenancy_ocid" {
  description = "OCI tenancy OCID"
  type        = string
}

variable "oci_profile" {
  description = "OCI configuration profile"
  type        = string
  default     = "TERRAFORM"
}

variable "region" {
  description = "OCI region"
  type        = string
  default     = "eu-frankfurt-1"
}

variable "project_name" {
  description = "Project name"
  type        = string
  default     = "GROUP107"
}

variable "environments" {
  description = "Project environments"
  type        = set(string)
  default     = ["DEV", "PROD"]
}
