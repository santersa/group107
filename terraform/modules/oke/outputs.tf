output "cluster_id" {
  description = "OKE cluster OCID"
  value       = oci_containerengine_cluster.this.id
}

output "node_pool_id" {
  description = "OKE node pool OCID"
  value       = oci_containerengine_node_pool.this.id
}

output "kubernetes_version" {
  description = "Kubernetes version"
  value       = var.kubernetes_version
}

output "node_image_name" {
  description = "Selected OKE worker node image"
  value       = local.oke_image_name
}

output "node_image_id" {
  description = "Selected OKE worker node image OCID"
  value       = local.oke_image_id
}
