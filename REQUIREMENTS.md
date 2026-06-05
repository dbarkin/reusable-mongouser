# Requirements

## Terraform

| Requirement | Minimum version | Notes |
|---|---|---|
| Terraform CLI | `>= 1.3` | Required for `optional()` typed object fields in variables |
| Provider: `mongodb/mongodbatlas` | `~> 1.15` | MongoDB Atlas official provider |
| Provider: `hashicorp/random` | `~> 3.6` | Used for generating secure passwords |

---

## MongoDB Atlas

- An existing **Atlas organisation** and **project**
- The `atlas_project_id` for the target project (found in Atlas UI under Project Settings)
- A **Service Account** or **API key pair** (public + private) with at least the
  **Project Owner** role — required to create and manage database users

### Creating an Atlas API key

1. Atlas UI → Organisation Settings → Access Manager → API Keys → **Create API Key**
2. Assign role: `Organisation Project Creator` (org level) or `Project Owner` (project level)
3. Add your IP or CIDR to the API key's access list
4. Store the public and private keys securely — the private key is only shown once

---

## Authentication

The provider resolves credentials in this order:

### Option 1 — Environment variables (recommended for CI/CD)

```bash
export MONGODB_ATLAS_PUBLIC_KEY="your-public-key"
export MONGODB_ATLAS_PRIVATE_KEY="your-private-key"
```

### Option 2 — Provider block in `main.tf`

```hcl
provider "mongodbatlas" {
  public_key  = var.atlas_public_key
  private_key = var.atlas_private_key
}
```

Then pass via `terraform.tfvars` or `-var` flags. Do **not** hardcode keys in `.tf` files.

### Option 3 — Service Account (OAuth 2.0, recommended for production)

```hcl
provider "mongodbatlas" {
  client_id     = var.atlas_client_id
  client_secret = var.atlas_client_secret
}
```

Service accounts support fine-grained scopes and token rotation.
See: https://www.mongodb.com/docs/atlas/configure-api-access/

---

## State backend

Terraform state contains **plain-text passwords** when `manage_password = true`.
A secure remote backend is strongly recommended.

### Recommended: S3 + DynamoDB (AWS)

```hcl
terraform {
  backend "s3" {
    bucket         = "your-tf-state-bucket"
    key            = "mongodb-atlas-users/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true          # SSE-S3 or SSE-KMS
    dynamodb_table = "tf-state-lock"
  }
}
```

### Alternative: Terraform Cloud / HCP Terraform

```hcl
terraform {
  cloud {
    organization = "your-org"
    workspaces {
      name = "mongodb-atlas-users"
    }
  }
}
```

State in Terraform Cloud is encrypted at rest and access-controlled by workspace permissions.

---

## Local development

```bash
# Required tools
terraform --version   # >= 1.3
```

No other local dependencies. The module uses only HCL — no scripts, no external binaries.

---

## Atlas cluster / data lake names

Scope `name` values in `terraform.tfvars` must exactly match the cluster or data lake
names as they appear in the Atlas UI (case-sensitive). Mismatches will result in a
provider error at apply time.
