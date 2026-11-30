resource "oci_identity_policy" "external_secrets" {
  compartment_id = var.compartment_id
  name           = "${var.project_name}-PROD-ESO-Policy"
  description    = "Allow External Secrets Operator to read OCI Vault secrets"

  statements = [
    "Allow any-user to read secret-bundles in compartment id ${var.compartment_id} where all {request.principal.type = 'workload', request.principal.namespace = 'external-secrets', request.principal.service_account = 'external-secrets', request.principal.cluster_id = '${module.oke.cluster_id}', target.vault.id = '${module.vault.vault_id}'}"
  ]

  freeform_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}

resource "oci_identity_policy" "app_object_storage" {
  compartment_id = var.compartment_id
  name           = "${var.project_name}-PROD-App-Storage-Policy"
  description    = "Allow application to access its Object Storage bucket"

  statements = [
    "Allow any-user to read objects in compartment id ${var.compartment_id} where all {request.principal.type = 'workload', request.principal.namespace = 'prod', request.principal.service_account = 'group107-app', request.principal.cluster_id = '${module.oke.cluster_id}', target.bucket.name = '${module.object_storage.bucket_name}'}"
  ]

  freeform_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}
