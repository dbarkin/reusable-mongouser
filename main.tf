resource "random_password" "this" {
  # Always generated, but only passed to Atlas when manage_password = true.
  # Keeping the resource unconditional avoids destroy/recreate cycles
  # when toggling the flag — the password stays in state as a dormant resource,
  # but is no longer referenced by the Atlas user after the flag is set to false.
  length           = 24
  special          = true
  override_special = "!#$%&*-_=+?" # subset safe for Atlas connection strings
  min_upper        = 2
  min_lower        = 2
  min_numeric      = 2
  min_special      = 2
}

resource "mongodbatlas_database_user" "this" {
  project_id         = var.project_id
  username           = var.username
  password           = var.manage_password ? random_password.this.result : null
  auth_database_name = var.auth_database

  roles {
    role_name     = var.role.role_name
    database_name = var.role.database_name
  }

  dynamic "scopes" {
    for_each = var.scopes
    content {
      name = scopes.value.name
      type = scopes.value.type
    }
  }

  labels {
    key   = "managed-by"
    value = "terraform"
  }

  lifecycle {
    # When manage_password = false the password field is null, so Terraform must
    # not attempt to diff or reset it on future plans — Atlas retains whatever
    # password was last set externally. This ignore is safe because the intent
    # of setting the flag to false is explicitly to hand off password ownership.
    ignore_changes = var.manage_password ? [] : [password]
  }
}
