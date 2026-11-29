output "vcn_id" {
  description = "VCN OCID"
  value       = oci_core_vcn.this.id
}

output "subnet_ids" {
  description = "Map of subnet OCIDs"

  value = {
    for name, subnet in oci_core_subnet.this :
    name => subnet.id
  }
}

output "nsg_ids" {
  description = "Map of network security group OCIDs"

  value = {
    for name, nsg in oci_core_network_security_group.this :
    name => nsg.id
  }
}
