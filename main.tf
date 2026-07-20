# main.tf — terraform-google-apigee-sharedflow
#
# Composite module: keystone `google_apigee_sharedflow.this` (the shared flow config bundle),
# plus `google_apigee_sharedflow_deployment` children via `for_each` over `var.deployments`, keyed
# by the caller's own map key (commonly the environment name).
#
# `revision` on both the keystone's `latest_revision_id` (computed) and the child deployment
# resource's `revision` (required) are `string`-typed — no `tonumber(...)` bridging needed here,
# unlike the sibling api-proxy composite module.

resource "google_apigee_sharedflow" "this" {
 name = var.name
 org_id = var.org_id
 config_bundle = var.config_bundle
 detect_md5hash = var.detect_md5hash

 deletion_policy = var.deletion_policy

 dynamic "timeouts" {
 for_each = var.timeouts != null ? [var.timeouts]: []
 content {
 create = try(timeouts.value.create, null)
 update = try(timeouts.value.update, null)
 delete = try(timeouts.value.delete, null)
 }
 }
}

resource "google_apigee_sharedflow_deployment" "this" {
 for_each = var.deployments

 org_id = var.org_id
 environment = each.value.environment
 sharedflow_id = google_apigee_sharedflow.this.name
 revision = coalesce(each.value.revision, google_apigee_sharedflow.this.latest_revision_id)

 service_account = each.value.service_account

 deletion_policy = each.value.deletion_policy

 dynamic "timeouts" {
 for_each = each.value.timeouts != null ? [each.value.timeouts]: []
 content {
 create = try(timeouts.value.create, null)
 update = try(timeouts.value.update, null)
 delete = try(timeouts.value.delete, null)
 }
 }
}
