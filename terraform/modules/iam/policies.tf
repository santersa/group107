resource "oci_identity_policy" "terraform" {
  compartment_id = oci_identity_compartment.project.id
  name           = "${var.project_name}-Terraform-Policy"
  description    = "Infrastructure management within project compartment"

  statements = [
    "Allow group ${oci_identity_group.terraform.name} to manage virtual-network-family in compartment id ${oci_identity_compartment.project.id}",
    "Allow group ${oci_identity_group.terraform.name} to manage cluster-family in compartment id ${oci_identity_compartment.project.id}",
    "Allow group ${oci_identity_group.terraform.name} to manage instance-family in compartment id ${oci_identity_compartment.project.id}",
    "Allow group ${oci_identity_group.terraform.name} to manage volume-family in compartment id ${oci_identity_compartment.project.id}",
    "Allow group ${oci_identity_group.terraform.name} to manage autonomous-database-family in compartment id ${oci_identity_compartment.project.id}",
    "Allow group ${oci_identity_group.terraform.name} to manage load-balancers in compartment id ${oci_identity_compartment.project.id}",
    "Allow group ${oci_identity_group.terraform.name} to manage repos in compartment id ${oci_identity_compartment.project.id}",
    "Allow group ${oci_identity_group.terraform.name} to read instance-images in compartment id ${oci_identity_compartment.project.id}",
    "Allow group ${oci_identity_group.terraform.name} to manage vaults in compartment id ${oci_identity_compartment.project.id}",
    "Allow group ${oci_identity_group.terraform.name} to manage keys in compartment id ${oci_identity_compartment.project.id}",
    "Allow group ${oci_identity_group.terraform.name} to manage secret-family in compartment id ${oci_identity_compartment.project.id}",
    "Allow group ${oci_identity_group.terraform.name} to manage buckets in compartment id ${oci_identity_compartment.project.id}",
    "Allow group ${oci_identity_group.terraform.name} to manage policies in compartment id ${oci_identity_compartment.project.id}"
  ]

  freeform_tags = {
    Project   = var.project_name
    ManagedBy = "Terraform"
  }
}

resource "oci_identity_policy" "jenkins" {
  for_each = var.environments

  compartment_id = oci_identity_compartment.project.id
  name           = "${var.project_name}-Jenkins-${each.key}-Policy"
  description    = "Jenkins CI/CD permissions for ${each.key}"

  statements = [
    "Allow group ${oci_identity_group.jenkins[each.key].name} to use clusters in compartment id ${oci_identity_compartment.environment[each.key].id}",
    "Allow group ${oci_identity_group.jenkins[each.key].name} to manage repos in compartment id ${oci_identity_compartment.environment[each.key].id}"
  ]

  freeform_tags = {
    Project     = var.project_name
    Environment = each.key
    ManagedBy   = "Terraform"
  }
}

resource "oci_identity_policy" "terraform_state" {
  compartment_id = var.tenancy_ocid
  name           = "${var.project_name}-Terraform-State-Policy"
  description    = "Access to Terraform remote state bucket"

  statements = [
    "Allow group ${oci_identity_group.terraform.name} to read buckets in tenancy where target.bucket.name = 'group107-terraform-state'",
    "Allow group ${oci_identity_group.terraform.name} to manage objects in tenancy where target.bucket.name = 'group107-terraform-state'"
  ]

  freeform_tags = {
    Project   = var.project_name
    ManagedBy = "Terraform"
  }
}
