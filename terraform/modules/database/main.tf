locals {
  name_prefix = lower("${var.project_name}-${var.environment}")

  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}

resource "oci_database_autonomous_database" "this" {
  compartment_id = var.compartment_id

  db_name      = var.db_name
  display_name = "${local.name_prefix}-adb"
  db_workload  = "OLTP"

  admin_password = var.admin_password

  compute_model           = "ECPU"
  compute_count           = var.compute_count
  data_storage_size_in_gb = var.storage_size_gb

  license_model = "LICENSE_INCLUDED"

  is_dedicated = false
  is_free_tier = false

  is_auto_scaling_enabled             = var.is_auto_scaling_enabled
  is_auto_scaling_for_storage_enabled = var.is_auto_scaling_for_storage_enabled
  is_local_data_guard_enabled         = false

  subnet_id              = var.database_subnet_id
  nsg_ids                = [var.database_nsg_id]
  private_endpoint_label = "${local.name_prefix}-adb"

  is_mtls_connection_required = true

  freeform_tags = local.common_tags
}
