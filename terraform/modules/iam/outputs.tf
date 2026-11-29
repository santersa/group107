output "project_compartment_id" {
  description = "Project compartment OCID"
  value       = oci_identity_compartment.project.id
}

output "environment_compartment_ids" {
  description = "Map of environment compartment OCIDs"
  value = {
    for name, compartment in oci_identity_compartment.environment :
    name => compartment.id
  }
}
