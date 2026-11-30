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

variable "kubernetes_version" {
  type = string
}

variable "cluster_type" {
  type = string
}

variable "node_shape" {
  type = string
}

variable "node_count" {
  type = number
}

variable "node_ocpus" {
  type = number
}

variable "node_memory_gbs" {
  type = number
}

variable "node_boot_volume_gbs" {
  type = number
}

variable "db_name" {
  type = string
}

variable "db_admin_password" {
  type      = string
  sensitive = true
}

variable "db_compute_count" {
  type    = number
  default = 2
}

variable "db_storage_size_gb" {
  type    = number
  default = 20
}

variable "api_allowed_cidrs" {
  description = "Trusted Kubernetes API client networks"
  type        = set(string)
  default     = []
}
