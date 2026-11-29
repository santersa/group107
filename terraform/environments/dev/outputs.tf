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
