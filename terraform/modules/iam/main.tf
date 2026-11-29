resource "oci_identity_compartment" "project" {
  compartment_id = var.tenancy_ocid
  name           = var.project_name
  description    = "Root compartment for ${var.project_name}"
  enable_delete  = false

  freeform_tags = {
    Project   = var.project_name
    ManagedBy = "Terraform"
  }
}

resource "oci_identity_compartment" "environment" {
  for_each = var.environments

  compartment_id = oci_identity_compartment.project.id
  name           = each.key
  description    = "${var.project_name} ${each.key} environment"
  enable_delete  = false

  freeform_tags = {
    Project     = var.project_name
    Environment = each.key
    ManagedBy   = "Terraform"
  }
}
