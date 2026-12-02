## Triple-Platform Cloud Infrastructure

Terraform for the account-level foundations of three clouds — AWS, Azure and GCP — kept in one
repository so the shared DNS hierarchy and the CI trust model stay consistent across them.

Uses [TF-Scripts](https://github.com/leecookson/tf-scripts) for terraform init, backend setup and the
plan/apply/destroy/state/import operations. Each top-level folder is an independent terraform root
with its own state:

| Folder  | Contents |
| ------- | -------- |
| `aws/`  | Route 53 root zone and subdomain delegations, email (DKIM/SPF) records, S3 + DynamoDB state backend, GitHub Actions OIDC trust |
| `azure/`| Public DNS zone for the `az.` subdomain |
| `gcp/`  | Project and API enablement, public DNS zone for the `gcp.` subdomain |

## Auth Model

The goal is a simple local workflow without long-lived credentials anywhere.

**Local development** uses native web-based authentication, so no static keys are stored on disk:

- AWS: IAM Identity Center (SSO) via `aws sso login`
- Azure: `az login`, backed by MFA and passkeys
- GCP: `gcloud auth application-default login`

**CI/CD** uses GitHub Actions with OIDC federation — short-lived tokens exchanged for a cloud role, no
stored secrets. Trust is scoped to the specific repositories that deploy, pinned to the default
branch, so a topic branch or pull request cannot assume a deploy role. See `aws/oidc.tf` and the
`github_deploy_repositories` variable.

DNS is rooted in Route 53. The `az.` and `gcp.` subdomains are delegated by NS record to Azure DNS and
Cloud DNS respectively, which is why the nameserver lists appear in `aws/dns.tf`.

## Core Cloud Infrastructure Resources

The root DNS zone setup lives here, along with global resources such as the email DNS records. Core
networking belongs here too. The philosophy is to keep critical account-level needs in this
repository; for a stable account it should change rarely. Workload resources belong in their own
repositories and consume these foundations.

## Configuration

Each root reads `terraform.tfvars` for values that are safe to publish. Values that should not appear
in a public repository — billing account IDs, subscription IDs — go in a gitignored
`secrets.auto.tfvars`, which terraform auto-loads. Copy the example and fill it in:

```sh
cp azure/secrets.auto.tfvars.example azure/secrets.auto.tfvars
cp gcp/secrets.auto.tfvars.example   gcp/secrets.auto.tfvars
```

## Usage

```sh
tfplan aws          # plan a root
tfapply aws         # plan, then apply
tfplan azure        # likewise for azure/ and gcp/
```

Human-readable output is written to `<folder>/work/plan.txt` and `<folder>/work/apply.txt`.
