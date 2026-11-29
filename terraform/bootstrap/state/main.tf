data "oci_objectstorage_namespace" "this" {
  compartment_id = var.tenancy_ocid
}

resource "oci_objectstorage_bucket" "terraform_state" {
  compartment_id = var.tenancy_ocid
  namespace      = data.oci_objectstorage_namespace.this.namespace
  name           = var.bucket_name

  access_type  = "NoPublicAccess"
  storage_tier = "Standard"
  versioning   = "Enabled"
  auto_tiering = "Disabled"

  freeform_tags = {
    Project   = var.project_name
    ManagedBy = "Terraform"
    Purpose   = "RemoteState"
  }

  lifecycle {
    prevent_destroy = true
  }
}
