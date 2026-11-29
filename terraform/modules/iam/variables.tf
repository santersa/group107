variable "tenancy_ocid" {
  description = "OCI tenancy OCID"
  type        = string
}

variable "project_name" {
  description = "Project compartment name"
  type        = string
  default     = "GROUP107"
}

variable "environments" {
  description = "Project environments"
  type        = set(string)
  default     = ["DEV", "PROD"]
}
