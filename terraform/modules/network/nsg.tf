resource "oci_core_network_security_group" "this" {
  for_each = toset([
    "lb",
    "api",
    "workers",
    "database"
  ])

  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this.id
  display_name   = "${local.name_prefix}-nsg-${each.key}"

  freeform_tags = local.common_tags
}
