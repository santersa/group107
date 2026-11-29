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

variable "compartment_id" {
  description = "Environment compartment OCID"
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

variable "vcn_cidr" {
  description = "VCN CIDR block"
  type        = string
}

variable "subnet_cidrs" {
  description = "Subnet CIDR blocks"

  type = object({
    public_lb        = string
    private_api      = string
    private_workers  = string
    private_database = string
  })
}
