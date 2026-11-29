module "iam" {
  source = "../../modules/iam"

  tenancy_ocid = var.tenancy_ocid
  project_name = var.project_name
  environments = var.environments
}
