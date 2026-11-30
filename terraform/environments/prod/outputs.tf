output "vcn_id" {
  value = module.network.vcn_id
}

output "subnet_ids" {
  value = module.network.subnet_ids
}

output "nsg_ids" {
  value = module.network.nsg_ids
}

output "oke_cluster_id" {
  value = module.oke.cluster_id
}

output "oke_node_pool_id" {
  value = module.oke.node_pool_id
}

output "oke_node_image_name" {
  value = module.oke.node_image_name
}

output "oke_kubernetes_version" {
  value = module.oke.kubernetes_version
}

output "database_id" {
  value = module.database.database_id
}

output "database_name" {
  value = module.database.database_name
}

output "database_private_endpoint" {
  value = module.database.private_endpoint
}

output "database_private_ip" {
  value = module.database.private_endpoint_ip
}

output "registry_repository_id" {
  description = "OCIR repository OCID"
  value       = module.registry.repository_id
}

output "registry_repository_name" {
  description = "OCIR repository name"
  value       = module.registry.repository_name
}

output "vault_id" {
  value = module.vault.vault_id
}

output "vault_key_id" {
  value = module.vault.key_id
}

output "vault_management_endpoint" {
  value = module.vault.management_endpoint
}

output "object_storage_bucket_name" {
  value = module.object_storage.bucket_name
}

output "object_storage_namespace" {
  value = module.object_storage.namespace
}
