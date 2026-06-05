terraform {
  required_providers {
    mongodbatlas = {
      source  = "mongodb/mongodbatlas"
      version = "~> 1.15"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

module "atlas_db_user" {
  source   = "./modules/atlas-db-user"
  for_each = { for u in var.db_users : u.username => u }

  project_id      = var.atlas_project_id
  username        = each.value.username
  auth_database   = each.value.auth_database
  manage_password = each.value.manage_password
  role            = each.value.role
  scopes          = each.value.scopes
}
