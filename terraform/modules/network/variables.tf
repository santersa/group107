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
  description = "CIDR blocks for network subnets"

  type = object({
    public_lb        = string
    private_api      = string
    private_workers  = string
    private_database = string
  })
}

variable "api_allowed_cidrs" {
  description = "Trusted CIDRs allowed to access the private Kubernetes API"
  type        = set(string)
  default     = []
}
