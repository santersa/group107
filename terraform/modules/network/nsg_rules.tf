locals {
  tcp_links = {
    lb_nodeport = {
      source = "lb"
      target = "workers"
      min    = 30000
      max    = 32767
    }

    lb_healthcheck = {
      source = "lb"
      target = "workers"
      min    = 10256
      max    = 10256
    }

    workers_api = {
      source = "workers"
      target = "api"
      min    = 6443
      max    = 6443
    }

    workers_control_plane = {
      source = "workers"
      target = "api"
      min    = 12250
      max    = 12250
    }

    api_workers = {
      source = "api"
      target = "workers"
      min    = 1
      max    = 65535
    }

    workers_database = {
      source = "workers"
      target = "database"
      min    = 1521
      max    = 1522
    }
  }
}

resource "oci_core_network_security_group_security_rule" "tcp_input" {
  #checkov:skip=CKV_OCI_21:Stateful connection tracking is intentionally enabled.
  for_each = local.tcp_links

  network_security_group_id = oci_core_network_security_group.this[each.value.target].id

  direction   = "INGRESS"
  protocol    = "6"
  source_type = "NETWORK_SECURITY_GROUP"
  source      = oci_core_network_security_group.this[each.value.source].id
  stateless   = false
  description = each.key

  tcp_options {
    destination_port_range {
      min = each.value.min
      max = each.value.max
    }
  }
}

resource "oci_core_network_security_group_security_rule" "tcp_output" {
  #checkov:skip=CKV2_OCI_2:TCP egress is restricted to explicitly defined destination NSGs.
  for_each = local.tcp_links

  network_security_group_id = oci_core_network_security_group.this[each.value.source].id

  direction        = "EGRESS"
  protocol         = "6"
  destination_type = "NETWORK_SECURITY_GROUP"
  destination      = oci_core_network_security_group.this[each.value.target].id
  stateless        = false
  description      = each.key

  tcp_options {
    destination_port_range {
      min = each.value.min
      max = each.value.max
    }
  }
}

resource "oci_core_network_security_group_security_rule" "lb_public_input" {
  #checkov:skip=CKV_OCI_21:Stateful tracking is used for public HTTP and HTTPS connections.
  for_each = toset(["80", "443"])

  network_security_group_id = oci_core_network_security_group.this["lb"].id

  direction   = "INGRESS"
  protocol    = "6"
  source_type = "CIDR_BLOCK"
  source      = "0.0.0.0/0"
  stateless   = false
  description = "Public HTTP/HTTPS access"

  tcp_options {
    destination_port_range {
      min = tonumber(each.key)
      max = tonumber(each.key)
    }
  }
}

resource "oci_core_network_security_group_security_rule" "workers_internal_input" {
  #checkov:skip=CKV_OCI_21:Stateful communication between OKE worker nodes.
  #checkov:skip=CKV2_OCI_2:Internal traffic is restricted to members of the workers NSG.
  network_security_group_id = oci_core_network_security_group.this["workers"].id

  direction   = "INGRESS"
  protocol    = "all"
  source_type = "NETWORK_SECURITY_GROUP"
  source      = oci_core_network_security_group.this["workers"].id
  stateless   = false
}

resource "oci_core_network_security_group_security_rule" "workers_internal_output" {
  #checkov:skip=CKV2_OCI_2:Internal egress is restricted to members of the workers NSG.
  network_security_group_id = oci_core_network_security_group.this["workers"].id

  direction        = "EGRESS"
  protocol         = "all"
  destination_type = "NETWORK_SECURITY_GROUP"
  destination      = oci_core_network_security_group.this["workers"].id
  stateless        = false
}

resource "oci_core_network_security_group_security_rule" "icmp_input" {
  #checkov:skip=CKV_OCI_21:Stateful ICMP rules support Path MTU Discovery.
  #checkov:skip=CKV2_OCI_2:ICMP protocol cannot carry TCP RDP connections.
  for_each = toset(["lb", "api", "workers"])

  network_security_group_id = oci_core_network_security_group.this[each.key].id

  direction   = "INGRESS"
  protocol    = "1"
  source_type = "CIDR_BLOCK"
  source      = "0.0.0.0/0"
  stateless   = false

  icmp_options {
    type = 3
    code = 4
  }
}

resource "oci_core_network_security_group_security_rule" "icmp_output" {
  #checkov:skip=CKV2_OCI_2:ICMP protocol cannot carry TCP RDP connections.
  for_each = toset(["lb", "api", "workers"])

  network_security_group_id = oci_core_network_security_group.this[each.key].id

  direction        = "EGRESS"
  protocol         = "1"
  destination_type = "CIDR_BLOCK"
  destination      = "0.0.0.0/0"
  stateless        = false

  icmp_options {
    type = 3
    code = 4
  }
}

resource "oci_core_network_security_group_security_rule" "api_oci_output" {
  network_security_group_id = oci_core_network_security_group.this["api"].id

  direction        = "EGRESS"
  protocol         = "6"
  destination_type = "SERVICE_CIDR_BLOCK"
  destination      = data.oci_core_services.this.services[0].cidr_block
  stateless        = false

  tcp_options {
    destination_port_range {
      min = 443
      max = 443
    }
  }
}

resource "oci_core_network_security_group_security_rule" "workers_oci_output" {
  #checkov:skip=CKV2_OCI_2:Egress is restricted to Oracle Services Network.
  network_security_group_id = oci_core_network_security_group.this["workers"].id

  direction        = "EGRESS"
  protocol         = "6"
  destination_type = "SERVICE_CIDR_BLOCK"
  destination      = data.oci_core_services.this.services[0].cidr_block
  stateless        = false
}

resource "oci_core_network_security_group_security_rule" "workers_internet_output" {
  for_each = toset(["80", "443"])

  network_security_group_id = oci_core_network_security_group.this["workers"].id

  direction        = "EGRESS"
  protocol         = "6"
  destination_type = "CIDR_BLOCK"
  destination      = "0.0.0.0/0"
  stateless        = false

  tcp_options {
    destination_port_range {
      min = tonumber(each.key)
      max = tonumber(each.key)
    }
  }
}

resource "oci_core_network_security_group_security_rule" "api_client_input" {
  #checkov:skip=CKV_OCI_21:Stateful Kubernetes API connections from trusted CIDRs.
  for_each = var.api_allowed_cidrs

  network_security_group_id = oci_core_network_security_group.this["api"].id

  direction   = "INGRESS"
  protocol    = "6"
  source_type = "CIDR_BLOCK"
  source      = each.value
  stateless   = false
  description = "Trusted Kubernetes API clients"

  tcp_options {
    destination_port_range {
      min = 6443
      max = 6443
    }
  }
}
