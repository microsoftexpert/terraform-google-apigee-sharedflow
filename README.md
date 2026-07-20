# ☁️ Google Cloud **Apigee Shared Flow** Terraform Module

> Manages an Apigee shared flow config bundle upload and its deployments to one or more
> environments. Targets `hashicorp/google ~> 7.0`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.12.0-7B42BC?logo=terraform)
![Provider](https://img.shields.io/badge/google-~%3E7.0-4285F4?logo=googlecloud)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Module Type](https://img.shields.io/badge/type-composite-8957E5)
![Resource Count](https://img.shields.io/badge/resources-2-2E7D32)
![Posture](https://img.shields.io/badge/posture-plan--only-174EA6)

---

## 🧩 Overview

- Provisions a single `google_apigee_sharedflow` — the shared flow's config bundle upload, the
 keystone.
- Deploys that shared flow to any number of environments via `google_apigee_sharedflow_deployment`,
 keyed by an arbitrary caller-chosen map key (commonly the environment name).
- Deploys `latest_revision_id` by default when a deployment entry does not pin a specific
 `revision` — both are `string`-typed here, so no numeric conversion is needed (contrast with
 the sibling `terraform-google-apigee-api-proxy` module).
- Structurally analogous to `terraform-google-apigee-api-proxy`, with reusable logic (shared flows are
 typically invoked from proxies via a `FlowCallout` policy) — this module does not manage that
 policy XML, only the shared flow bundle and its deployment lifecycle.

> 💡 **Why it matters:** shared flows are Apigee's reusable-logic primitive — the same
> authentication, logging, or rate-limiting flow can be uploaded once and invoked from many API
> proxies. Modeling the bundle upload and its environment deployments as one composite module
> lets a single `apply` roll out a new shared flow revision everywhere it's deployed.

---

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules actively maintained and continually improving. Thank you for being part of the community!

---

## 🗺️ Where this fits

```mermaid
flowchart LR
 ORG["terraform-google-apigee-organization<br/>(required)"]:::keystone
 ENV["terraform-google-apigee-environment<br/>(required per deployment)"]:::sibling
 THIS["terraform-google-apigee-sharedflow<br/>(this module — composite)"]:::thismodule
 FLOWHOOK["terraform-google-apigee-flowhook<br/>(future batch)"]:::sibling

 ORG -.->|"name -> org_id"| THIS
 ENV -.->|"name -> environment"| THIS
 THIS -.->|"name -> sharedflow"| FLOWHOOK

 classDef thismodule fill:#4285F4,color:#FFFFFF,stroke:#174EA6,stroke-width:1px;
 classDef keystone fill:#174EA6,color:#FFFFFF,stroke:#174EA6,stroke-width:1px;
 classDef sibling fill:#E8EAED,color:#202124,stroke:#9AA0A6,stroke-width:1px;
```

---

## 🧬 What this builds

```mermaid
flowchart TB
 subgraph Inputs
 NAME["var.name"]
 ORGID["var.org_id"]
 BUNDLE["var.config_bundle"]
 HASH["var.detect_md5hash"]
 DEPLOY["var.deployments (map, for_each)"]
 end

 KEYSTONE["google_apigee_sharedflow.this"]:::keystone
 CHILD["google_apigee_sharedflow_deployment.this<br/>(for_each over var.deployments)"]:::child

 NAME --> KEYSTONE
 ORGID --> KEYSTONE
 BUNDLE --> KEYSTONE
 HASH --> KEYSTONE

 KEYSTONE -->|"name, latest_revision_id (string, no conversion)"| CHILD
 DEPLOY --> CHILD
 ORGID --> CHILD

 KEYSTONE --> OUTID["id, name, latest_revision_id, revisions"]
 CHILD --> OUTDEP["deployment_ids"]

 classDef keystone fill:#174EA6,color:#FFFFFF,stroke:#174EA6,stroke-width:1px;
 classDef child fill:#4285F4,color:#FFFFFF,stroke:#174EA6,stroke-width:1px;
```

**Resource inventory**: `google_apigee_sharedflow.this` (keystone) + `google_apigee_sharedflow_deployment.this`
(`for_each` children).

---

## ✅ Provider / Versions

| Item | Value |
|---|---|
| Terraform | `>= 1.12.0` |
| `google` provider | `~> 7.0` |
| Provider block | None — the caller configures `google` |

**Schema notes that bite**:

- `org_id` is CONFIRMED via a live doc example ("Example Usage - Apigee Sharedflow With
 Organization") to consume the organization's `.name` output (equivalently its GCP project ID),
 NOT `.id` — mirroring the identical exception already confirmed on `terraform-google-apigee-api-proxy`.
- No live doc example exists at all for `google_apigee_sharedflow_deployment` — its cross-reference
 forms (`environment`, `sharedflow_id`) are INFERRED from the structurally identical legacy
 sibling `google_apigee_api_deployment`. See `SCOPE.md` for the full evidence chain.
- `revision` on the deployment resource is `string` — the SAME type as
 `google_apigee_sharedflow.this.latest_revision_id`. No `tonumber(...)` bridging is needed here,
 unlike the api-proxy composite module.
- `config_bundle` is a file path, not inline content — a content change at the same path is
 invisible to Terraform unless `detect_md5hash` also changes.

---

## 🔑 Required IAM Roles

- `roles/apigee.developerAdmin` or `roles/apigee.admin` — shared flow upload and deployment.
- `roles/apigee.deployer` — narrower role sufficient for deployment-only pipelines.

---

## ☁️ GCP Prerequisites

- `apigee.googleapis.com` enabled.
- An Apigee organization and target environment(s) must already exist.
- The config bundle zip must exist at `config_bundle`'s path at plan/apply time.

---

## 📁 Module Structure

```
terraform-google-apigee-sharedflow/
├── providers.tf # required_providers + required_version
├── variables.tf # name, org_id, config_bundle, detect_md5hash, deletion_policy, timeouts, deployments
├── main.tf # google_apigee_sharedflow.this + google_apigee_sharedflow_deployment.this (for_each)
├── outputs.tf # id, name, latest_revision_id, revisions, deployment_ids
├── README.md
├── SCOPE.md
└── examples/
 └── basic/
```

---

## ⚙️ Quick Start

```hcl
data "archive_file" "sharedflow_bundle" {
  type        = "zip"
  source_dir  = "${path.module}/bundle"
  output_path = "${path.module}/bundle.zip"
}

module "apigee_sharedflow" {
  source = "git::https://github.com/microsoftexpert/terraform-google-apigee-sharedflow.git?ref=v1.0.0"

  name          = "shared-logging"
  org_id        = module.apigee_org.name
  config_bundle = data.archive_file.sharedflow_bundle.output_path

  deployments = {
    dev = {
      environment = module.apigee_env_dev.name
    }
  }
}
```

> ℹ️ The caller configures the `google` provider block with valid ADC, Workload Identity
> Federation, or a service-account key per our authentication model.

---

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Source module |
|---|---|---|
| `org_id` | `string` | `terraform-google-apigee-organization` (required, CONFIRMED `.name`) |
| `deployments[*].environment` | `string` | `terraform-google-apigee-environment` (required per entry, INFERRED `.name`) |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | Terraform-internal id | None in this batch |
| `name` | Shared flow name | Future `terraform-google-apigee-flowhook` (as `sharedflow`) |
| `latest_revision_id` | Most recent revision id (string) | Used directly — no conversion needed |
| `deployment_ids` | Map of child deployment ids | None in this batch |

No `self_link`.

---

## 📚 Example Library

<details>
<summary><strong>1 · Minimal shared flow, no deployments</strong></summary>

```hcl
module "apigee_sharedflow" {
  source = "git::https://github.com/microsoftexpert/terraform-google-apigee-sharedflow.git?ref=v1.0.0"

  name          = "shared-logging"
  org_id        = module.apigee_org.name
  config_bundle = data.archive_file.sharedflow_bundle.output_path
}
```
> ℹ️ Uploads the shared flow bundle but deploys it nowhere. Useful for a "build" stage separate
> from a "deploy" stage.
</details>

<details>
<summary><strong>2 · Single environment deployment (deploy latest revision)</strong></summary>

```hcl
module "apigee_sharedflow" {
  source = "git::https://github.com/microsoftexpert/terraform-google-apigee-sharedflow.git?ref=v1.0.0"

  name          = "shared-logging"
  org_id        = module.apigee_org.name
  config_bundle = data.archive_file.sharedflow_bundle.output_path

  deployments = {
    dev = {
      environment = module.apigee_env_dev.name
    }
  }
}
```
</details>

<details>
<summary><strong>3 · Multi-environment deployment</strong></summary>

```hcl
module "apigee_sharedflow" {
  source = "git::https://github.com/microsoftexpert/terraform-google-apigee-sharedflow.git?ref=v1.0.0"

  name          = "shared-logging"
  org_id        = module.apigee_org.name
  config_bundle = data.archive_file.sharedflow_bundle.output_path

  deployments = {
    dev  = { environment = module.apigee_env_dev.name }
    test = { environment = module.apigee_env_test.name }
    prod = { environment = module.apigee_env_prod.name }
  }
}
```
</details>

<details>
<summary><strong>4 · Pinning a specific revision</strong></summary>

```hcl
module "apigee_sharedflow" {
  source = "git::https://github.com/microsoftexpert/terraform-google-apigee-sharedflow.git?ref=v1.0.0"

  name          = "shared-logging"
  org_id        = module.apigee_org.name
  config_bundle = data.archive_file.sharedflow_bundle.output_path

  deployments = {
    prod = {
      environment = module.apigee_env_prod.name
      revision    = "3"
    }
  }
}
```
> ⚠️ Pinning a revision means new bundle uploads will NOT automatically roll out to this
> environment until the pinned `revision` value is also updated. Note this argument is a
> `string`, not a number, unlike the api-proxy composite module's equivalent field.
</details>

<details>
<summary><strong>5 · Deployment with a dedicated service account</strong></summary>

```hcl
module "apigee_sharedflow" {
  source = "git::https://github.com/microsoftexpert/terraform-google-apigee-sharedflow.git?ref=v1.0.0"

  name          = "shared-logging"
  org_id        = module.apigee_org.name
  config_bundle = data.archive_file.sharedflow_bundle.output_path

  deployments = {
    prod = {
      environment     = module.apigee_env_prod.name
      service_account = "apigee-sharedflow-runtime@casey-prod-apigee.iam.gserviceaccount.com"
    }
  }
}
```
</details>

<details>
<summary><strong>6 · Detecting in-place bundle content changes</strong></summary>

```hcl
data "archive_file" "sharedflow_bundle" {
  type        = "zip"
  source_dir  = "${path.module}/bundle"
  output_path = "${path.module}/bundle.zip"
}

module "apigee_sharedflow" {
  source = "git::https://github.com/microsoftexpert/terraform-google-apigee-sharedflow.git?ref=v1.0.0"

  name           = "shared-logging"
  org_id         = module.apigee_org.name
  config_bundle  = data.archive_file.sharedflow_bundle.output_path
  detect_md5hash = md5(join("", [for f in fileset("${path.module}/bundle", "**") : filemd5("${path.module}/bundle/${f}")]))
}
```
> 💡 `config_bundle`'s path string alone does not change between runs producing the same
> `bundle.zip` filename — `detect_md5hash` closes that gap by hashing the source directory's
> actual contents.
</details>

<details>
<summary><strong>7 · Custom deletion_policy (ABANDON for a throwaway test shared flow)</strong></summary>

```hcl
module "apigee_sharedflow" {
  source = "git::https://github.com/microsoftexpert/terraform-google-apigee-sharedflow.git?ref=v1.0.0"

  name            = "scratch-sharedflow"
  org_id          = module.apigee_org.name
  config_bundle   = data.archive_file.sharedflow_bundle.output_path
  deletion_policy = "ABANDON"
}
```
</details>

<details>
<summary><strong>8 · Per-deployment deletion_policy override</strong></summary>

```hcl
module "apigee_sharedflow" {
  source = "git::https://github.com/microsoftexpert/terraform-google-apigee-sharedflow.git?ref=v1.0.0"

  name          = "shared-logging"
  org_id        = module.apigee_org.name
  config_bundle = data.archive_file.sharedflow_bundle.output_path

  deployments = {
    dev = {
      environment     = module.apigee_env_dev.name
      deletion_policy = "DELETE"
    }
  }
}
```
</details>

<details>
<summary><strong>9 · Custom keystone and deployment timeouts</strong></summary>

```hcl
module "apigee_sharedflow" {
  source = "git::https://github.com/microsoftexpert/terraform-google-apigee-sharedflow.git?ref=v1.0.0"

  name          = "shared-logging"
  org_id        = module.apigee_org.name
  config_bundle = data.archive_file.sharedflow_bundle.output_path

  timeouts = {
    create = "10m"
    update = "10m"
    delete = "10m"
  }

  deployments = {
    prod = {
      environment = module.apigee_env_prod.name
      timeouts = {
        create = "5m"
        update = "5m"
        delete = "5m"
      }
    }
  }
}
```
</details>

<details>
<summary><strong>10 · Reading deployment ids</strong></summary>

```hcl
output "prod_deployment_id" {
  value = module.apigee_sharedflow.deployment_ids["prod"]
}
```
</details>

<details>
<summary><strong>11 · Shared logging flow invoked from multiple proxies</strong></summary>

```hcl
module "apigee_sharedflow_logging" {
  source = "git::https://github.com/microsoftexpert/terraform-google-apigee-sharedflow.git?ref=v1.0.0"

  name          = "shared-logging"
  org_id        = module.apigee_org.name
  config_bundle = data.archive_file.logging_bundle.output_path

  deployments = {
    dev  = { environment = module.apigee_env_dev.name }
    prod = { environment = module.apigee_env_prod.name }
  }
}
```
> ℹ️ Any number of API proxies can invoke this shared flow via a `FlowCallout` policy referencing
> `module.apigee_sharedflow_logging.name` — this module does not manage that policy XML itself,
> only the shared flow's own bundle and deployment lifecycle.
</details>

<details>
<summary><strong>12 · Build-then-deploy two-stage pipeline pattern</strong></summary>

```hcl
module "apigee_sharedflow_build" {
  source = "git::https://github.com/microsoftexpert/terraform-google-apigee-sharedflow.git?ref=v1.0.0"

  name          = "shared-logging"
  org_id        = module.apigee_org.name
  config_bundle = data.archive_file.sharedflow_bundle.output_path
  # No `deployments` in the build stage — a later `apply` in a separate root module adds them.
}
```
</details>

<details>
<summary><strong>13 · Removing a deployment (shrink the map)</strong></summary>

```hcl
module "apigee_sharedflow" {
  source = "git::https://github.com/microsoftexpert/terraform-google-apigee-sharedflow.git?ref=v1.0.0"

  name          = "shared-logging"
  org_id        = module.apigee_org.name
  config_bundle = data.archive_file.sharedflow_bundle.output_path

  deployments = {
    # "test" removed — only its own deployment resource is destroyed; "dev" and "prod"
    # are untouched because for_each keys them independently of list position.
    dev  = { environment = module.apigee_env_dev.name }
    prod = { environment = module.apigee_env_prod.name }
  }
}
```
</details>

<details>
<summary><strong>14 · Reading revision metadata</strong></summary>

```hcl
output "sharedflow_revisions" {
  value = module.apigee_sharedflow.revisions
}

output "sharedflow_metadata" {
  value = module.apigee_sharedflow.meta_data
}
```
</details>

<details>
<summary><strong>15 · 🏗️ End-to-end composition</strong></summary>

```hcl
module "apigee_org" {
  source = "git::https://github.com/microsoftexpert/terraform-google-apigee-organization.git?ref=v1.0.0"

  project_id          = "casey-prod-apigee"
  analytics_region    = "us-central1"
  disable_vpc_peering = true
}

module "apigee_env_dev" {
  source = "git::https://github.com/microsoftexpert/terraform-google-apigee-environment.git?ref=v1.0.0"

  org_id = module.apigee_org.id
  name   = "dev"
}

module "apigee_env_prod" {
  source = "git::https://github.com/microsoftexpert/terraform-google-apigee-environment.git?ref=v1.0.0"

  org_id = module.apigee_org.id
  name   = "prod"
}

data "archive_file" "sharedflow_bundle" {
  type        = "zip"
  source_dir  = "${path.module}/bundle"
  output_path = "${path.module}/bundle.zip"
}

module "apigee_sharedflow" {
  source = "git::https://github.com/microsoftexpert/terraform-google-apigee-sharedflow.git?ref=v1.0.0"

  name          = "shared-logging"
  org_id        = module.apigee_org.name
  config_bundle = data.archive_file.sharedflow_bundle.output_path

  deployments = {
    dev = {
      environment = module.apigee_env_dev.name
    }
    prod = {
      environment = module.apigee_env_prod.name
    }
  }
}
```
</details>

---

## 📥 Inputs

| Group | Variables |
|---|---|
| Identity | `name`, `org_id` |
| Bundle | `config_bundle`, `detect_md5hash` |
| Lifecycle | `deletion_policy`, `timeouts` |
| Deployments | `deployments` |

<details>
<summary>Full <code>object</code> schemas</summary>

```hcl
variable "name" {
  type = string
}

variable "org_id" {
  type = string
}

variable "config_bundle" {
  type = string
}

variable "detect_md5hash" {
  type    = string
  default = null
}

variable "deletion_policy" {
  type    = string
  default = "PREVENT"
}

variable "timeouts" {
  type = object({
    create = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default = null
}

variable "deployments" {
  type = map(object({
    environment     = string
    revision        = optional(string)
    service_account = optional(string)
    deletion_policy = optional(string, "PREVENT")
    timeouts = optional(object({
      create = optional(string)
      update = optional(string)
      delete = optional(string)
    }))
  }))
  default = {}
}
```
</details>

---

## 🧾 Outputs

| Output | Description |
|---|---|
| `id` | Terraform-internal id of the shared flow |
| `name` | Shared flow name |
| `latest_revision_id` | Most recent revision id (string) |
| `md5hash` | Base64 MD5 hash of the uploaded bundle |
| `revisions` | List of all known revisions |
| `meta_data` | created_at/last_modified_at/sub_type metadata |
| `deployment_ids` | Map of child deployment ids |

No `self_link` output.

---

## 🧠 Architecture Notes

- `org_id` is CONFIRMED to consume `.name`, not `.id` — see Provider gotchas in `SCOPE.md`.
- `revision` needs no type bridging here: both the deployment resource's `revision` and the
 keystone's `latest_revision_id` are `string` — contrast with the api-proxy composite module's
 `tonumber(...)` requirement.
- `for_each` over `var.deployments` — removing one entry destroys only that entry's deployment.
- No `override`/`sequenced_rollout` arguments exist on this deployment resource — confirmed
 absent, unlike its api-proxy sibling.

---

## 🧱 Design Principles

| Concern | Secure default | Opt-out (explicit) |
|---|---|---|
| Shared flow deletion | `deletion_policy = "PREVENT"` | Caller sets `"DELETE"` or `"ABANDON"` explicitly |
| Deployment deletion | `deletion_policy = "PREVENT"` per entry | Caller sets `"DELETE"` or `"ABANDON"` per entry |
| Deployed revision | Defaults to `latest_revision_id` | Caller pins a specific `revision` per entry |

---

## 🚀 Runbook

```bash
terraform init -backend=false
terraform validate
terraform fmt -check
```

Pin `?ref=v1.0.0` — never a branch. This library is plan-only; a human applies from CI with valid
credentials.

---

## 🧪 Testing

`validate`/`fmt -check` confirm structural and syntactic correctness only, including that
`config_bundle` resolves to a valid string expression — they do NOT confirm the bundle path
exists or contains a valid Apigee shared flow structure, nor that the target environment accepts
the deployment (quota, existing conflicting deployments, and bundle validation errors surface
only at `apply` time).

---

## 💬 Example Output

```
id = "organizations/casey-prod-apigee/sharedflows/shared-logging"
name = "shared-logging"
latest_revision_id = "2"
deployment_ids = {
 "dev" = "organizations/casey-prod-apigee/environments/dev/sharedflows/shared-logging/revisions/2/deployments"
 "prod" = "organizations/casey-prod-apigee/environments/prod/sharedflows/shared-logging/revisions/2/deployments"
}
```

---

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| New bundle upload doesn't trigger an update | `config_bundle`'s path string didn't change | Supply a changing `detect_md5hash` |
| Deployment fails referencing an unrecognized shared flow | `sharedflow_id` cross-reference form was assumed incorrectly in hand-written HCL outside this module | Use this module's `name` output, matching the module's own INFERRED convention |
| Invoking proxy can't find the shared flow | `FlowCallout` policy XML references the wrong name | Confirm the `SharedFlowBundle` name in the calling proxy's policy matches `module.apigee_sharedflow.name` |

---

## 🔗 Related Docs

- [`google_apigee_sharedflow` resource docs](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/apigee_sharedflow)
- [`google_apigee_sharedflow_deployment` resource docs](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/apigee_sharedflow_deployment)
- `terraform-google-apigee-organization`, `terraform-google-apigee-environment` — required parent modules
- `terraform-google-apigee-api-proxy` — structurally analogous sibling module
- This module's [`SCOPE.md`](./SCOPE.md)
