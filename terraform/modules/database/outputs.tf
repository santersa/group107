output "database_id" {
  description = "Autonomous Database OCID"
  value       = oci_database_autonomous_database.this.id
}

output "database_name" {
  description = "Database name"
  value       = oci_database_autonomous_database.this.db_name
}

output "private_endpoint" {
  description = "Database private endpoint"
  value       = oci_database_autonomous_database.this.private_endpoint
}

output "private_endpoint_ip" {
  description = "Database private IP address"
  value       = oci_database_autonomous_database.this.private_endpoint_ip
}
