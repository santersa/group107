locals {
  subnets = {
    public_lb = {
      cidr           = var.subnet_cidrs.public_lb
      dns_label      = "lb"
      private        = false
      route_table_id = oci_core_route_table.public.id
    }

    private_api = {
      cidr           = var.subnet_cidrs.private_api
      dns_label      = "api"
      private        = true
      route_table_id = oci_core_route_table.private.id
    }

    private_workers = {
      cidr           = var.subnet_cidrs.private_workers
      dns_label      = "workers"
      private        = true
      route_table_id = oci_core_route_table.private.id
    }

    private_database = {
      cidr           = var.subnet_cidrs.private_database
      dns_label      = "database"
      private        = true
      route_table_id = oci_core_route_table.database.id
    }
  }
}

resource "oci_core_subnet" "this" {
  for_each = local.subnets

  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this.id
  display_name   = "${local.name_prefix}-${replace(each.key, "_", "-")}"
  cidr_block     = each.value.cidr
  dns_label      = each.value.dns_label

  prohibit_public_ip_on_vnic = each.value.private
  route_table_id             = each.value.route_table_id

  security_list_ids = [
    oci_core_security_list.restricted.id
  ]

  freeform_tags = local.common_tags
}
