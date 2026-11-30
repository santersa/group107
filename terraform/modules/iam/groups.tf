resource "oci_identity_group" "terraform" {
  compartment_id = var.tenancy_ocid
  name           = "${var.project_name}-Terraform"
  description    = "Terraform infrastructure management"

  freeform_tags = {
    Project   = var.project_name
    ManagedBy = "Terraform"
  }
}

resource "oci_identity_group" "jenkins" {
  for_each = var.environments

  compartment_id = var.tenancy_ocid
  name           = "${var.project_name}-Jenkins-${each.key}"
  description    = "Jenkins CI/CD access to ${each.key}"

  freeform_tags = {
    Project     = var.project_name
    Environment = each.key
    ManagedBy   = "Terraform"
  }
}
