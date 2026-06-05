variable "project_id" {
  description = "MongoDB Atlas project ID"
  type        = string
}

variable "username" {
  description = "Database username"
  type        = string
}

variable "auth_database" {
  description = "Authentication database (almost always 'admin' in Atlas)"
  type        = string
  default     = "admin"
}

variable "role" {
  description = "Single role assigned to this user"
  type = object({
    role_name     = string
    database_name = string
  })
}

variable "manage_password" {
  description = <<-EOT
    Controls whether Terraform manages the password for this user.

    true  (default) — Terraform owns the password. A random_password is generated,
                      passed to Atlas, and stored in state. Use this on initial creation.

    false           — Terraform stops managing the password. The resource is created
                      (or updated) with password = null, and ignore_changes is applied
                      so subsequent plans never diff on password. Use this after the
                      user has been created and you want to remove the secret from state.

    Workflow:
      1. Deploy with manage_password = true  →  user created, password in state.
      2. Rotate or record the password externally (Atlas UI, Secrets Manager, etc.).
      3. Set manage_password = false, re-run terraform apply  →  password removed from
         the resource block; Atlas keeps the existing password untouched.
  EOT
  type        = bool
  default     = true
}

variable "scopes" {
  description = "List of cluster or data lake scopes this user can access"
  type = list(object({
    name = string
    type = string # "CLUSTER" or "DATA_LAKE"
  }))
  default = []

  validation {
    condition     = alltrue([for s in var.scopes : contains(["CLUSTER", "DATA_LAKE"], s.type)])
    error_message = "Each scope type must be either 'CLUSTER' or 'DATA_LAKE'."
  }
}
