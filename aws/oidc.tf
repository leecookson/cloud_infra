module "github-oidc-provider" {
  depends_on = [aws_iam_policy.terraform]
  source     = "terraform-module/github-oidc-provider/aws"
  version    = "~> 2.2"

  create_oidc_provider = true
  create_oidc_role     = true
  role_name            = "github-actions-oidc-role"

  # Scoped to the repos that actually deploy, on the default branch only, so a
  # topic branch or a pull request cannot assume a role holding TerraformDeploy.
  repositories = var.github_deploy_repositories

  oidc_role_attach_policies = [aws_iam_policy.terraform.arn]
}

output "github_oidc_role_arn" {
  value = module.github-oidc-provider.oidc_role
}
