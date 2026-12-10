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

variable "account_monthly_budget_usd" {
  description = "Monthly spend for the whole account above which budget alerts fire."
  type        = number
  default     = 30
}

variable "project_monthly_budgets_usd" {
  description = <<-EOT
    Monthly budgets per project, keyed by the value of the Project cost allocation tag.
    Only spend on resources carrying that tag is counted, and only from the day the tag
    was activated.
  EOT
  type        = map(number)
  default = {
    "stfc-mcp" = 10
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
