data "oci_objectstorage_namespace" "this" {
  compartment_id = var.tenancy_ocid
}

resource "oci_objectstorage_bucket" "terraform_state" {
  #checkov:skip=CKV_OCI_9:Oracle-managed encryption is used for this demo. Customer-managed keys are recommended for production.
  compartment_id = var.tenancy_ocid
  namespace      = data.oci_objectstorage_namespace.this.namespace
  name           = var.bucket_name

  access_type           = "NoPublicAccess"
  storage_tier          = "Standard"
  versioning            = "Enabled"
  object_events_enabled = true
  auto_tiering          = "Disabled"

  freeform_tags = {
    Project   = var.project_name
    ManagedBy = "Terraform"
    Purpose   = "RemoteState"
  }

  lifecycle {
    prevent_destroy = true
  }
}
