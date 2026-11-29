resource "oci_core_security_list" "restricted" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this.id
  display_name   = "${local.name_prefix}-sl-restricted"

  freeform_tags = local.common_tags
}
