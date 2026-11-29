module "network" {
  source = "../../modules/network"

  compartment_id = var.compartment_id
  project_name   = var.project_name
  environment    = var.environment
  vcn_cidr       = var.vcn_cidr
  subnet_cidrs   = var.subnet_cidrs
}
