# Private network for managed databases.
#
# Consumers (currently stfc-mcp's Aurora cluster) live in their own repos and read the ids below
# from SSM rather than from this state, so networking stays owned here and a consumer's CI role
# needs no EC2 networking rights.
#
# Deliberately private-only: no internet gateway, no NAT. Clients reach the database through the
# RDS Data API, which needs no network path into the VPC. The only egress is to S3 through a free
# gateway endpoint, used by aws_s3.table_import_from_s3 for bulk loads.
#
# Applied locally only, with the SSO AdministratorAccess role. This repo is the account's bootstrap
# layer, and TerraformDeploy (iam.tf) deliberately denies VPC, subnet and route-table lifecycle
# actions so that no CI role can build or tear down networking. Replacing or repairing these
# resources is therefore an administrator action by design, not a CI gap to close.

locals {
  data_vpc_name = "data-private"

  # db.serverless (Aurora Serverless v2) is orderable in us-east-1a/c/d/e/f as of 2026-12. A DB
  # subnet group needs two AZs; us-east-1e is avoided because it often lacks newer classes.
  data_subnets = {
    "us-east-1a" = "10.10.0.0/26"
    "us-east-1c" = "10.10.0.64/26"
  }
}

resource "aws_vpc" "data" {
  cidr_block           = "10.10.0.0/24"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(var.default_tags, { Name = local.data_vpc_name })
}

resource "aws_subnet" "data" {
  for_each = local.data_subnets

  vpc_id            = aws_vpc.data.id
  availability_zone = each.key
  cidr_block        = each.value

  tags = merge(var.default_tags, { Name = "${local.data_vpc_name}-${each.key}" })
}

resource "aws_route_table" "data" {
  vpc_id = aws_vpc.data.id

  tags = merge(var.default_tags, { Name = local.data_vpc_name })
}

resource "aws_route_table_association" "data" {
  for_each = aws_subnet.data

  subnet_id      = each.value.id
  route_table_id = aws_route_table.data.id
}

resource "aws_vpc_endpoint" "data_s3" {
  vpc_id            = aws_vpc.data.id
  service_name      = "com.amazonaws.us-east-1.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.data.id]

  tags = merge(var.default_tags, { Name = "${local.data_vpc_name}-s3" })
}

# No ingress: nothing connects over TCP. Egress is limited to S3 for bulk imports.
resource "aws_security_group" "stfc_mcp_db" {
  name        = "stfc-mcp-db"
  description = "stfc-mcp Aurora cluster: Data API only, S3 egress for imports"
  vpc_id      = aws_vpc.data.id

  tags = merge(var.default_tags, { Name = "stfc-mcp-db" })
}

resource "aws_vpc_security_group_egress_rule" "stfc_mcp_db_s3" {
  security_group_id = aws_security_group.stfc_mcp_db.id
  description       = "S3 via gateway endpoint"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  prefix_list_id    = aws_vpc_endpoint.data_s3.prefix_list_id
}

# Published for consumers. These are resource ids, not secrets.
resource "aws_ssm_parameter" "data_vpc_id" {
  name  = "/cloud_infra/network/data/vpc_id"
  type  = "String"
  value = aws_vpc.data.id
  tags  = var.default_tags
}

resource "aws_ssm_parameter" "data_subnet_ids" {
  name  = "/cloud_infra/network/data/subnet_ids"
  type  = "StringList"
  value = join(",", [for s in aws_subnet.data : s.id])
  tags  = var.default_tags
}

resource "aws_ssm_parameter" "stfc_mcp_db_sg_id" {
  name  = "/cloud_infra/network/data/stfc_mcp_db_sg_id"
  type  = "String"
  value = aws_security_group.stfc_mcp_db.id
  tags  = var.default_tags
}
