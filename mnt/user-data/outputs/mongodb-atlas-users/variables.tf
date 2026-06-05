variable "atlas_project_id" {
  description = "MongoDB Atlas project ID where all users will be created"
  type        = string
}

variable "db_users" {
  description = "List of MongoDB Atlas database users to create"
  type = list(object({
    username        = string
    auth_database   = optional(string, "admin")   # almost always "admin" for Atlas SCRAM auth
    manage_password = optional(bool, true)         # set to false to drop password from state after initial creation

    role = object({
      role_name     = string
      database_name = string
    })

    scopes = list(object({
      name = string
      type = string # "CLUSTER" or "DATA_LAKE"
    }))
  }))
}
