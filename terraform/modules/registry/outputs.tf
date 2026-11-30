output "repository_id" {
  description = "OCIR repository OCID"
  value       = oci_artifacts_container_repository.this.id
}

output "repository_name" {
  description = "OCIR repository name"
  value       = oci_artifacts_container_repository.this.display_name
}
