# No `self_link` output and no labels-related output: confirmed absent from both resources.

output "id" {
 description = "Terraform-internal id of the shared flow."
 value = google_apigee_sharedflow.this.id
}

output "name" {
 description = "ID of the shared flow. Consumed as `sharedflow_id` by any sibling deployment resource authored outside this module, and as `sharedflow` by terraform-google-apigee-flowhook."
 value = google_apigee_sharedflow.this.name
}

output "latest_revision_id" {
 description = "The id (string) of the most recently created revision for this shared flow."
 value = google_apigee_sharedflow.this.latest_revision_id
}

output "md5hash" {
 description = "Base 64 MD5 hash of the uploaded config bundle, as computed by the Apigee API."
 value = google_apigee_sharedflow.this.md5hash
}

output "revisions" {
 description = "List of all revisions of this shared flow known to Apigee."
 value = google_apigee_sharedflow.this.revision
}

output "meta_data" {
 description = "Metadata describing the shared flow (created_at, last_modified_at, sub_type)."
 value = google_apigee_sharedflow.this.meta_data
}

output "deployment_ids" {
 description = "Map of Terraform-internal ids for each environment deployment, keyed identically to var.deployments."
 value = { for k, v in google_apigee_sharedflow_deployment.this: k => v.id }
}
