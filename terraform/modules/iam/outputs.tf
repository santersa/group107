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

output "terraform_group_id" {
  description = "Terraform IAM group OCID"
  value       = oci_identity_group.terraform.id
}

output "jenkins_group_ids" {
  description = "Jenkins IAM group OCIDs"
  value = {
    for name, group in oci_identity_group.jenkins :
    name => group.id
  }
}
