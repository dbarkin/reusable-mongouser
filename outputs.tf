output "username" {
  description = "The Atlas database username"
  value       = mongodbatlas_database_user.this.username
}

output "auth_database" {
  description = "The authentication database"
  value       = mongodbatlas_database_user.this.auth_database_name
}

output "password" {
  description = "The generated password (sensitive). Null when manage_password = false."
  sensitive   = true
  value       = var.manage_password ? random_password.this.result : null
}

output "manage_password" {
  description = "Whether Terraform is currently managing the password for this user"
  value       = var.manage_password
}
