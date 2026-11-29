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

variable "vcn_id" {
  description = "VCN OCID"
  type        = string
}

variable "api_subnet_id" {
  description = "Private Kubernetes API subnet OCID"
  type        = string
}

variable "workers_subnet_id" {
  description = "Private worker nodes subnet OCID"
  type        = string
}

variable "lb_subnet_id" {
  description = "Public load balancer subnet OCID"
  type        = string
}

variable "api_nsg_id" {
  description = "Kubernetes API NSG OCID"
  type        = string
}

variable "workers_nsg_id" {
  description = "Worker nodes NSG OCID"
  type        = string
}

variable "kubernetes_version" {
  description = "OKE Kubernetes version"
  type        = string
}

variable "cluster_type" {
  description = "OKE cluster type"
  type        = string
  default     = "BASIC_CLUSTER"

  validation {
    condition = contains([
      "BASIC_CLUSTER",
      "ENHANCED_CLUSTER"
    ], var.cluster_type)

    error_message = "Invalid OKE cluster type."
  }
}

variable "node_shape" {
  description = "Worker node compute shape"
  type        = string
  default     = "VM.Standard.A1.Flex"
}

variable "node_count" {
  description = "Number of worker nodes"
  type        = number
  default     = 1
}

variable "node_ocpus" {
  description = "OCPUs per worker node"
  type        = number
  default     = 1
}

variable "node_memory_gbs" {
  description = "Memory per worker node in GB"
  type        = number
  default     = 6
}

variable "node_boot_volume_gbs" {
  description = "Worker node boot volume size in GB"
  type        = number
  default     = 50
}

variable "pods_cidr" {
  description = "Kubernetes pods CIDR"
  type        = string
  default     = "10.244.0.0/16"
}

variable "services_cidr" {
  description = "Kubernetes services CIDR"
  type        = string
  default     = "10.96.0.0/16"
}
