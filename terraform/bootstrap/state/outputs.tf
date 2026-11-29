output "bucket_name" {
  description = "Terraform remote state bucket name"
  value       = oci_objectstorage_bucket.terraform_state.name
}

output "namespace" {
  description = "OCI Object Storage namespace"
  value       = data.oci_objectstorage_namespace.this.namespace
}

output "region" {
  description = "OCI region"
  value       = var.region
}

output "bucket_id" {
  description = "Terraform state bucket identifier"
  value       = oci_objectstorage_bucket.terraform_state.id
}
