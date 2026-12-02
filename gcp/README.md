# GCP Cloud Infrastructure

Holds the project definition, API enablement and the public DNS zone for `gcp.cookson.pro`, delegated
by NS record from the Route 53 root zone in [`../aws/dns.tf`](../aws/dns.tf).

## Install gcloud

https://cloud.google.com/sdk/docs/install

## Authentication

Local deploys use web-based login, so no static credentials are stored:

```sh
gcloud auth application-default login
```

The terraform provider detects the installed `gcloud` CLI and uses it to retrieve credentials.

## General Usage

GCP requires specific APIs to be enabled before they can be used, so
[`projects.tf`](./projects.tf) manages that list declaratively via `gcp_service_list`.

## Configuration

`billing_account_id` is read from `secrets.auto.tfvars`, which is gitignored. Copy the example and
fill it in:

```sh
cp secrets.auto.tfvars.example secrets.auto.tfvars
```
