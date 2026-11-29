data "oci_identity_availability_domains" "this" {
  compartment_id = var.compartment_id
}

data "oci_containerengine_node_pool_option" "this" {
  node_pool_option_id = "all"
  compartment_id      = var.compartment_id
}

locals {
  oke_images = {
    for source in data.oci_containerengine_node_pool_option.this.sources :
    source.source_name => source.image_id
    if can(regex(
      "^Oracle-Linux-9\\.[0-9]+-aarch64-.*-OKE-${trimprefix(var.kubernetes_version, "v")}-",
      source.source_name
    ))
  }

  oke_image_name = reverse(sort(keys(local.oke_images)))[0]
  oke_image_id   = local.oke_images[local.oke_image_name]
}
