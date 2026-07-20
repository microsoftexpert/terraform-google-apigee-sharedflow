# variables.tf — terraform-google-apigee-sharedflow
#
# Composite module: keystone `google_apigee_sharedflow.this` (the shared flow config bundle) plus
# child `google_apigee_sharedflow_deployment` deployments via `for_each`, keyed by the caller's
# own map key (commonly the environment name).
#
# CONFIRMED via a live executable doc example ("Example Usage - Apigee Sharedflow With
# Organization"): `google_apigee_sharedflow.org_id` is populated from
# `google_project.project.project_id` in that example — an Apigee organization's `name` and its
# backing GCP project's ID are the same string by GCP design, so this module treats `org_id` as
# consuming the organization's `.name` output, NOT `.id`, mirroring the identical exception
# already confirmed on the sibling `terraform-google-apigee-api-proxy` module.
#
# INFERRED (no live example exists at all for `google_apigee_sharedflow_deployment` — its upstream
# doc page has no "Example Usage" section whatsoever): the child deployment resource's
# `environment`, `sharedflow_id`, and `org_id` arguments are modeled by direct structural analogy
# to the confirmed legacy sibling `google_apigee_api_deployment` (`environment` -> `.name`,
# `proxy_id` -> `.name` despite its `_id` suffix, `org_id` -> chained org name/project id).
# `sharedflow_id` plays the identical role `proxy_id` plays there, including the same `_id` suffix
# despite consuming `.name` — treated as INFERRED, not confirmed, until a future provider doc
# update adds a richer example.
#
# SCHEMA NOTE THAT BITES: unlike the api-proxy family's `google_apigee_environment_api_revision_deployment.revision`
# (type `number`), `google_apigee_sharedflow_deployment.revision` is type `string` — the SAME type
# as `google_apigee_sharedflow.this.latest_revision_id`. No `tonumber(...)` bridging is needed
# here, despite the superficial structural similarity to the api-proxy composite module.
#
# NO `labels` VARIABLE — confirmed absent from both resources' schemas.

variable "name" {
 description = <<-EOT
 ID of the shared flow (`google_apigee_sharedflow.this.name`). Required. This is a force-new
 field.
 EOT
 type = string

 validation {
 condition = length(trimspace(var.name)) > 0
 error_message = "name: must be a non-empty string."
 }
}

variable "org_id" {
 description = <<-EOT
 Apigee organization name this shared flow belongs to (`google_apigee_sharedflow.this.org_id`).
 Required.

 CONFIRMED via a live executable doc example to consume the organization's `.name` output
 (equivalently its GCP project ID), NOT `.id` — see the module-level comment in this file.
 Sourceable from `terraform-google-apigee-organization`'s own `name` output.
 EOT
 type = string

 validation {
 condition = length(trimspace(var.org_id)) > 0
 error_message = "org_id: must be a non-empty string."
 }
}

variable "config_bundle" {
 description = <<-EOT
 Path to the shared flow config zip bundle (`google_apigee_sharedflow.this.config_bundle`).
 Required. Typically the `output_path` of a `data.archive_file` bundling a shared flow's
 `sharedflowbundle/` directory.
 EOT
 type = string
}

variable "detect_md5hash" {
 description = <<-EOT
 Optional hash of the local config bundle (`google_apigee_sharedflow.this.detect_md5hash`),
 computed by the caller using any Terraform hash function (commonly `filemd5(...)` or
 `filesha256(...)` against the source directory, not the zip itself, since zip byte layout is
 not stable across runs). A change in this value triggers an update even if `config_bundle`'s
 path string does not change. Defaults to `null`.
 EOT
 type = string
 default = null
}

variable "deletion_policy" {
 description = <<-EOT
 Whether Terraform is prevented from destroying this shared flow
 (`google_apigee_sharedflow.this.deletion_policy`). One of `"DELETE"`, `"ABANDON"`, or
 `"PREVENT"`.

 Defaults to `"PREVENT"` — a house extension over the provider's own native `"DELETE"` default.
 EOT
 type = string
 default = "PREVENT"

 validation {
 condition = contains(["DELETE", "ABANDON", "PREVENT"], var.deletion_policy)
 error_message = "deletion_policy: must be one of \"DELETE\", \"ABANDON\", or \"PREVENT\"."
 }
}

variable "timeouts" {
 description = <<-EOT
 Optional create/update/delete timeouts for `google_apigee_sharedflow.this`.
 EOT
 type = object({
 create = optional(string)
 update = optional(string)
 delete = optional(string)
 })
 default = null
}

variable "deployments" {
 description = <<-EOT
 Map of environment deployments for this shared flow, each becoming one
 `google_apigee_sharedflow_deployment`. Keyed by an arbitrary caller-chosen key (commonly the
 environment name itself) — via `for_each`, never `count`, so removing one entry never
 re-indexes its siblings. Default `{}` (bundle uploaded but not yet deployed to any
 environment).

 Each entry:
 ```
 {
 environment = string # required — Apigee environment (INFERRED bare `.name`, not `.id`)
 revision = optional(string) # optional — pins a specific revision; null deploys latest_revision_id
 service_account = optional(string) # optional service account email the deployed shared flow runs as
 deletion_policy = optional(string, "PREVENT") # one of DELETE, ABANDON, PREVENT
 timeouts = optional(object({
 create = optional(string)
 update = optional(string)
 delete = optional(string)
 }))
 }
 ```

 When `revision` is left `null`, the module deploys `google_apigee_sharedflow.this.latest_revision_id`
 directly — both are `string`-typed, so no `tonumber(...)` conversion is needed here (unlike
 the api-proxy composite module's deployment resource).
 EOT
 type = map(object({
 environment = string
 revision = optional(string)
 service_account = optional(string)
 deletion_policy = optional(string, "PREVENT")
 timeouts = optional(object({
 create = optional(string)
 update = optional(string)
 delete = optional(string)
 }))
 }))
 default = {}

 validation {
 condition = alltrue([
 for k, v in var.deployments: contains(["DELETE", "ABANDON", "PREVENT"], v.deletion_policy)
 ])
 error_message = "deployments: each entry's deletion_policy must be one of \"DELETE\", \"ABANDON\", or \"PREVENT\"."
 }
}
