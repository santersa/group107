module "network" {
  source = "../../modules/network"

  compartment_id    = var.compartment_id
  project_name      = var.project_name
  environment       = var.environment
  vcn_cidr          = var.vcn_cidr
  subnet_cidrs      = var.subnet_cidrs
  api_allowed_cidrs = var.api_allowed_cidrs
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

module "database" {
  source = "../../modules/database"

  compartment_id = var.compartment_id
  project_name   = var.project_name
  environment    = var.environment

  database_subnet_id = module.network.subnet_ids["private_database"]
  database_nsg_id    = module.network.nsg_ids["database"]

  db_name        = var.db_name
  admin_password = var.db_admin_password

  compute_count   = var.db_compute_count
  storage_size_gb = var.db_storage_size_gb

  is_auto_scaling_enabled             = false
  is_auto_scaling_for_storage_enabled = false
}

module "registry" {
  source = "../../modules/registry"

  compartment_id  = var.compartment_id
  project_name    = var.project_name
  environment     = var.environment
  repository_name = "app"
}

module "vault" {
  source = "../../modules/vault"

  compartment_id = var.compartment_id
  project_name   = var.project_name
  environment    = var.environment
}

module "object_storage" {
  source = "../../modules/object-storage"

  compartment_id = var.compartment_id
  project_name   = var.project_name
  environment    = var.environment
}
