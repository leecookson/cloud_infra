variable "terraform_backend_bucket_name" {
  type    = string
  default = "cookson-pro-tf-backend"
}

variable "terraform_backend_dynamo_table_name" {
  type    = string
  default = "cookson-pro-tf-backend"
}

variable "default_tags" {
  type = map(any)
  default = {
    "terraform" = "true",
    "project"   = "cloud_infra"
  }
}

variable "github_deploy_repositories" {
  description = <<-EOT
    Repositories allowed to assume the deploy roles, in GitHub's OIDC subject
    format. A value containing a colon is used verbatim after the "repo:"
    prefix, so pinning a ref here restricts the trust to that branch.
  EOT
  type        = list(string)
  default = [
    "leecookson/cloud_infra:ref:refs/heads/main",
    "leecookson/site_infra:ref:refs/heads/main",
  ]
}
