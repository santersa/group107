data "oci_objectstorage_namespace" "this" {}

resource "oci_objectstorage_bucket" "this" {
  compartment_id = var.compartment_id
  namespace      = data.oci_objectstorage_namespace.this.namespace
  name           = lower("${var.project_name}-${var.environment}-app-data")

  access_type  = "NoPublicAccess"
  storage_tier = "Standard"
  versioning   = "Enabled"

  freeform_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}
