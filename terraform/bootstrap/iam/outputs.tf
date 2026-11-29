output "project_compartment_id" {
  description = "Project compartment OCID"
  value       = module.iam.project_compartment_id
}

output "environment_compartment_ids" {
  description = "Environment compartment OCIDs"
  value       = module.iam.environment_compartment_ids
}
