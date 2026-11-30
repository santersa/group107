resource "oci_core_security_list" "restricted" {
  #checkov:skip=CKV_OCI_19:Empty security list does not permit SSH ingress.
  #checkov:skip=CKV_OCI_16:Network access is managed exclusively through NSGs.

  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this.id
  display_name   = "${local.name_prefix}-sl-restricted"

  freeform_tags = local.common_tags
}
