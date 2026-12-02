variable "project_id" {
  type = string
}

variable "billing_account_id" {
  type      = string
  sensitive = true
}
