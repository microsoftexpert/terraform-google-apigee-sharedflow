terraform {
 required_version = ">= 1.12.0"
 required_providers {
 google = {
 source = "hashicorp/google"
 version = "~> 7.0"
 }
 archive = {
 source = "hashicorp/archive"
 version = "~> 2.4"
 }
 }
}

provider "google" {}

module "apigee_org" {
 source = "git::https://github.com/microsoftexpert/terraform-google-apigee-organization.git?ref=v1.0.0"

 project_id = "casey-prod-apigee"
 analytics_region = "us-central1"
 disable_vpc_peering = true
}

module "apigee_env_dev" {
 source = "git::https://github.com/microsoftexpert/terraform-google-apigee-environment.git?ref=v1.0.0"

 org_id = module.apigee_org.id
 name = "dev"
}

data "archive_file" "sharedflow_bundle" {
 type = "zip"
 source_dir = "${path.module}/bundle"
 output_path = "${path.module}/bundle.zip"
}

module "apigee_sharedflow" {
 source = "git::https://github.com/microsoftexpert/terraform-google-apigee-sharedflow.git?ref=v1.0.0"

 name = "shared-logging"
 org_id = module.apigee_org.name
 config_bundle = data.archive_file.sharedflow_bundle.output_path

 deployments = {
 dev = {
 environment = module.apigee_env_dev.name
 }
 }
}

output "sharedflow_id" {
 value = module.apigee_sharedflow.id
}
