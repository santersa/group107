data "oci_objectstorage_namespace" "this" {}

resource "oci_objectstorage_bucket" "this" {
  #checkov:skip=CKV_OCI_9:Oracle-managed encryption is used for this demo. Customer-managed keys are recommended for production.
  compartment_id = var.compartment_id
  namespace      = data.oci_objectstorage_namespace.this.namespace
  name           = lower("${var.project_name}-${var.environment}-app-data")

  access_type           = "NoPublicAccess"
  storage_tier          = "Standard"
  versioning            = "Enabled"
  object_events_enabled = true
  freeform_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}
