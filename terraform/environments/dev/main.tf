module "network" {
  source = "../../modules/network"

  compartment_id = var.compartment_id
  project_name   = var.project_name
  environment    = var.environment
  vcn_cidr       = var.vcn_cidr
  subnet_cidrs   = var.subnet_cidrs
}

module "oke" {
  source = "../../modules/oke"

  compartment_id = var.compartment_id
  project_name   = var.project_name
  environment    = var.environment

  vcn_id            = module.network.vcn_id
  api_subnet_id     = module.network.subnet_ids["private_api"]
  workers_subnet_id = module.network.subnet_ids["private_workers"]
  lb_subnet_id      = module.network.subnet_ids["public_lb"]

  api_nsg_id     = module.network.nsg_ids["api"]
  workers_nsg_id = module.network.nsg_ids["workers"]

  kubernetes_version = var.kubernetes_version
  cluster_type       = var.cluster_type

  node_shape           = var.node_shape
  node_count           = var.node_count
  node_ocpus           = var.node_ocpus
  node_memory_gbs      = var.node_memory_gbs
  node_boot_volume_gbs = var.node_boot_volume_gbs
}
