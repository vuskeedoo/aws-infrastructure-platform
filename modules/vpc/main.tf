data "aws_region" "current" {}

locals {
  zones = { for i, z in var.zones : z => i }

  networks = merge([
    for tier, offset in { edge = 0, app = 4, db = 8 } : {
      for z, i in local.zones :
      "${tier}-${z}" => {
        zone = z
        tier = tier
        cidr = cidrsubnet(var.cidr, 4, offset + i)
      }
    }
  ]...)

  gateways = {
    for z, i in local.zones :
    z => i
    if var.nat_mode == "per_az" || (var.nat_mode == "single" && i == 0)
  }
}

resource "aws_vpc" "this" {
  cidr_block           = var.cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = merge(var.tags, { Name = var.name })

  lifecycle {
    precondition {
      condition = (
        length(local.zones) >= 2 &&
        length(local.zones) <= 3 &&
        endswith(var.cidr, "/16") &&
        contains(["per_az", "single", "none"], var.nat_mode)
      )
      error_message = "Pass a /16, two or three zones and a supported NAT topology."
    }
  }
}

resource "aws_subnet" "tier" {
  for_each = local.networks

  vpc_id                  = aws_vpc.this.id
  availability_zone       = each.value.zone
  cidr_block              = each.value.cidr
  map_public_ip_on_launch = false

  tags = merge(
    var.tags,
    { Name = "${var.name}-${each.key}" },
    each.value.tier == "app" ? {
      "kubernetes.io/role/internal-elb" = "1"
      "karpenter.sh/discovery"          = var.name
    } : each.value.tier == "edge" ? { "kubernetes.io/role/elb" = "1" } : {}
  )
}

resource "aws_internet_gateway" "edge" {
  vpc_id = aws_vpc.this.id
  tags   = var.tags
}

resource "aws_eip" "nat" {
  for_each = local.gateways

  domain = "vpc"
  tags   = var.tags
}

resource "aws_nat_gateway" "this" {
  for_each = local.gateways

  subnet_id     = aws_subnet.tier["edge-${each.key}"].id
  allocation_id = aws_eip.nat[each.key].id

  depends_on = [aws_internet_gateway.edge]
  tags       = var.tags
}

resource "aws_route_table" "tier" {
  for_each = local.networks

  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.name}-${each.key}" })
}

resource "aws_route_table_association" "tier" {
  for_each = local.networks

  route_table_id = aws_route_table.tier[each.key].id
  subnet_id      = aws_subnet.tier[each.key].id
}

resource "aws_route" "internet" {
  for_each = local.zones

  route_table_id         = aws_route_table.tier["edge-${each.key}"].id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.edge.id
}

resource "aws_route" "nat" {
  for_each = { for z, i in local.zones : z => i if var.nat_mode != "none" }

  route_table_id         = aws_route_table.tier["app-${each.key}"].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.this[var.nat_mode == "single" ? var.zones[0] : each.key].id
}

resource "aws_vpc_endpoint" "s3" {
  vpc_id            = aws_vpc.this.id
  service_name      = "com.amazonaws.${data.aws_region.current.region}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [for z in var.zones : aws_route_table.tier["app-${z}"].id]
  tags              = var.tags
}

resource "aws_security_group" "endpoints" {
  name_prefix = "${var.name}-endpoints-"
  description = "Private API endpoints from application subnets"
  vpc_id      = aws_vpc.this.id
  tags        = var.tags
}

resource "aws_vpc_security_group_ingress_rule" "tls" {
  for_each = local.zones

  security_group_id = aws_security_group.endpoints.id
  cidr_ipv4         = aws_subnet.tier["app-${each.key}"].cidr_block
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  description       = "TLS from private application tier"
}

resource "aws_vpc_endpoint" "api" {
  for_each = var.interface_endpoints

  vpc_id              = aws_vpc.this.id
  private_dns_enabled = true
  service_name        = "com.amazonaws.${data.aws_region.current.region}.${each.key}"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = [for z in var.zones : aws_subnet.tier["app-${z}"].id]
  security_group_ids  = [aws_security_group.endpoints.id]
  tags                = var.tags
}

resource "aws_flow_log" "this" {
  count = var.flow_log_bucket_arn == null ? 0 : 1

  traffic_type         = "ALL"
  vpc_id               = aws_vpc.this.id
  log_destination_type = "s3"
  log_destination      = var.flow_log_bucket_arn
  tags                 = var.tags
}
