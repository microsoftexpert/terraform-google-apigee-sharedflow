# SCOPE.md — terraform-google-apigee-sharedflow

## Design intent

A composite module managing an Apigee shared flow's config bundle upload
(`google_apigee_sharedflow.this`, the keystone) and its deployments to one or more environments
(`google_apigee_sharedflow_deployment`, `for_each`-keyed children). Structurally analogous to the
sibling `terraform-google-apigee-api-proxy` module, with one confirmed type difference — see Provider
gotchas.

## In scope

- `google_apigee_sharedflow.this` (keystone, standalone per shared flow name/org).
- `google_apigee_sharedflow_deployment` (`for_each` over `var.deployments`, keyed by caller-chosen
  key, commonly the environment name).

## Out of scope / consumed by id

- `terraform-google-apigee-organization` — required, referenced via `org_id` using the parent's own
  `.name` output (CONFIRMED via a live doc example on the keystone — see Provider gotchas).
- `terraform-google-apigee-environment` — required per deployment entry, referenced via `environment`
  using the parent's own `.name` output (INFERRED — no live example exists for the deployment
  resource at all; see Provider gotchas).

## Consumes

| Input | Type | Source module |
|---|---|---|
| `org_id` | `string` | `terraform-google-apigee-organization` (required, CONFIRMED `.name`) |
| `deployments[*].environment` | `string` | `terraform-google-apigee-environment` (required per entry, INFERRED `.name`) |

## 🔑 Required IAM Roles

- `roles/apigee.developerAdmin` or `roles/apigee.admin` — shared flow upload and deployment.
- `roles/apigee.deployer` — narrower role sufficient for deployment-only pipelines.

## ☁️ GCP Prerequisites

- `apigee.googleapis.com` enabled.
- An Apigee organization and target environment(s) must already exist.
- The config bundle zip must exist at `config_bundle`'s path at plan/apply time.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | Terraform-internal id of the shared flow | None in this batch |
| `name` | Shared flow name | `terraform-google-apigee-flowhook` (as `sharedflow`) |
| `latest_revision_id` | Most recent revision id (string) | Used directly — no conversion needed |
| `deployment_ids` | Map of child deployment ids | None in this batch |

No `self_link`.

## Provider gotchas

- **`org_id` -> `.name`, NOT `.id`** — CONFIRMED via the live "Example Usage - Apigee Sharedflow
  With Organization" doc example, which populates `google_apigee_sharedflow.org_id` from
  `google_project.project.project_id`. An Apigee organization's `name` and its backing GCP
  project's ID are the same string by GCP design, matching the identical exception already
  confirmed on `terraform-google-apigee-api-proxy`.
- **No live example exists at all** for `google_apigee_sharedflow_deployment` — its upstream doc
  page has no "Example Usage" section whatsoever (confirmed by direct fetch of the raw markdown
  source). Its `environment`, `sharedflow_id`, and `org_id` cross-reference forms are INFERRED by
  direct structural analogy to the confirmed legacy sibling `google_apigee_api_deployment`
  (`environment` -> `.name`, `proxy_id` -> `.name` despite its `_id` suffix, `org_id` -> chained
  org name/project id). `sharedflow_id` plays the identical role `proxy_id` plays there, including
  the same `_id`-suffix-but-consumes-`.name` exception — treated as inferred, not confirmed.
- **`revision` type: `string`, not `number`** — unlike the api-proxy family's
  `google_apigee_environment_api_revision_deployment.revision` (type `number`, requiring a
  `tonumber(...)` bridge from the proxy's `string`-typed `latest_revision_id`),
  `google_apigee_sharedflow_deployment.revision` is `string` — the SAME type as
  `google_apigee_sharedflow.this.latest_revision_id`. No conversion needed here; do not blindly
  copy the api-proxy module's `tonumber(...)` pattern into this module.
- **`google_apigee_sharedflow_deployment.timeouts` supports all three of create/update/delete** —
  unlike the api-proxy family's deployment resource, whose `timeouts` block omits `update`.
- **`config_bundle` is a path, not inline content** — changing the file's content without changing
  its path is invisible to Terraform unless `detect_md5hash` is also supplied and changes.

## Design decisions

- `var.deployments[*].revision` defaults to `null`. When unset, the module deploys
  `google_apigee_sharedflow.this.latest_revision_id` directly (string-to-string, no conversion) —
  deploying whatever the most recently uploaded bundle revision is, rather than requiring the
  caller to track revision numbers by hand across every `apply`.
- No `override`/`sequenced_rollout` arguments exist on `google_apigee_sharedflow_deployment` —
  confirmed absent from its schema, unlike its api-proxy sibling resource.
