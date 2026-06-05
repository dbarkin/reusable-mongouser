# MongoDB Atlas Database Users — Terraform Module

Manages multiple MongoDB Atlas database users from a single `terraform.tfvars` file.
Each user is created with a randomly generated password. Password lifecycle is
controlled per-user via the `manage_password` flag, allowing secrets to be removed
from Terraform state after initial provisioning.

---

## Repository structure

```
.
├── README.md
├── REQUIREMENTS.md
├── main.tf                        # Root: iterates db_users, calls module per user
├── variables.tf                   # Root inputs: atlas_project_id, db_users list
├── outputs.tf                     # Root outputs: usernames + passwords (sensitive)
├── terraform.tfvars.example       # Copy → terraform.tfvars, fill in values
└── modules/
    └── atlas-db-user/
        ├── main.tf                # random_password + mongodbatlas_database_user
        ├── variables.tf           # Per-user inputs including manage_password flag
        └── outputs.tf             # username, auth_database, password, manage_password
```

---

## Quick start

```bash
# 1. Copy and edit the example vars file
cp terraform.tfvars.example terraform.tfvars

# 2. Set Atlas API credentials (see REQUIREMENTS.md for alternatives)
export MONGODB_ATLAS_PUBLIC_KEY="your-public-key"
export MONGODB_ATLAS_PRIVATE_KEY="your-private-key"

# 3. Init, plan, apply
terraform init
terraform plan
terraform apply
```

---

## Input variables

### Root

| Name | Type | Default | Description |
|---|---|---|---|
| `atlas_project_id` | `string` | — | MongoDB Atlas project ID |
| `db_users` | `list(object)` | — | List of users to create (see schema below) |

### `db_users` object schema

| Field | Type | Default | Description |
|---|---|---|---|
| `username` | `string` | — | Atlas database username |
| `auth_database` | `string` | `"admin"` | Authentication database (almost always `admin`) |
| `manage_password` | `bool` | `true` | Whether Terraform owns the password (see below) |
| `role.role_name` | `string` | — | Atlas built-in or custom role name |
| `role.database_name` | `string` | — | Database the role applies to |
| `scopes` | `list(object)` | — | Cluster or data lake scopes for this user |
| `scopes[].name` | `string` | — | Cluster or data lake name |
| `scopes[].type` | `string` | — | `"CLUSTER"` or `"DATA_LAKE"` |

---

## Outputs

| Name | Sensitive | Description |
|---|---|---|
| `db_users` | yes | Map of username → `{ username, auth_database, password }` |

Retrieve after apply:

```bash
terraform output -json db_users
```

---

## Password lifecycle (`manage_password`)

Atlas allows the `password` argument to be removed from configuration after user
creation without affecting the user or the password in Atlas.

| `manage_password` | Behaviour |
|---|---|
| `true` (default) | Terraform generates a 24-char random password, sets it on creation, stores it in state |
| `false` | `password = null` is passed to the resource; `lifecycle.ignore_changes` suppresses future diffs; Atlas retains whatever password was last set |

**Recommended workflow:**

```
Step 1 — Initial deploy
  manage_password = true
  terraform apply
  → user created, password stored in state

Step 2 — Record the password externally
  terraform output -json db_users
  → copy password to your secrets manager / vault / etc.

Step 3 — Remove password from state
  manage_password = false
  terraform apply
  → no change in Atlas, password field dropped from state
```

> **Note:** The `random_password` resource is intentionally kept alive when
> `manage_password = false`. This prevents a destroy/recreate cycle if the flag
> is toggled back to `true` in future.

---

## Scope types

| Value | Description |
|---|---|
| `CLUSTER` | Restricts user access to a named Atlas cluster |
| `DATA_LAKE` | Restricts user access to a named Atlas Data Lake |

---

## Common Atlas built-in roles

| Role | Scope |
|---|---|
| `read` | Read-only on specified database |
| `readWrite` | Read/write on specified database |
| `dbAdmin` | Admin on specified database (no user management) |
| `readAnyDatabase` | Read-only across all databases (set `database_name = "admin"`) |
| `readWriteAnyDatabase` | Read/write across all databases (set `database_name = "admin"`) |
| `atlasAdmin` | Full Atlas admin |
| `clusterMonitor` | Monitoring only |

Full list: https://www.mongodb.com/docs/atlas/security-add-mongodb-users/#built-in-roles

---

## State management notes

- Passwords are marked `sensitive = true` — they won't appear in `plan` or `apply` output
- All passwords are stored as **plain-text** in the Terraform state file — secure your state backend (S3 + SSE, Terraform Cloud, etc.)
- Use `for_each` keyed by username (not `count`) — removing a user from the list destroys only that user without index shifting
- The `managed-by: terraform` label is applied to all users for visibility in the Atlas UI

---

## Importing existing users

```bash
# Format: project_id-username-auth_database_name
terraform import 'module.atlas_db_user["my_user"].mongodbatlas_database_user.this' \
  64f1a2b3c4d5e6f7a8b9c0d1-my_user-admin
```

> After import, Terraform will attempt to reset the password if `manage_password = true`.
> Set `manage_password = false` before importing if you do not want Terraform to touch it.
