# Azure Cloud Infrastructure

Holds the public DNS zone for `az.cookson.pro`, delegated by NS record from the Route 53 root zone in
[`../aws/dns.tf`](../aws/dns.tf).

## Install Azure CLI

https://learn.microsoft.com/en-us/cli/azure/install-azure-cli

## Authentication

Local deploys use web-based login, so no static credentials are stored:

```sh
az login
```

The terraform provider picks up the resulting CLI session. `tf-scripts` reads the active subscription
and tenant from `az account list` at plan time.

## Configuration

`azure_subscription_id` is read from `secrets.auto.tfvars`, which is gitignored. Copy the example and
fill in the subscription:

```sh
cp secrets.auto.tfvars.example secrets.auto.tfvars
```
