locals {
  repository_name = lower("${var.project_name}/${var.environment}/${var.repository_name}")
}

resource "oci_artifacts_container_repository" "this" {
  compartment_id = var.compartment_id
  display_name   = local.repository_name
  is_public      = false
  is_immutable   = false

  freeform_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}
