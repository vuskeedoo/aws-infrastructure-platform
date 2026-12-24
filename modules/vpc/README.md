# VPC

Use a /16 IPv4 range with distinct application, edge and isolated database subnets per zone. NAT is configurable. Enable flow logs by supplying an authorized S3 destination ARN. Endpoints incur charges except S3 gateway routes.

From this directory run `terraform init -backend=false`, then `terraform test`. The tests check configuration with simulated inputs. See [examples](../../examples) for usage.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.11, < 2.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | = 6.45.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_aws"></a> [aws](#provider\_aws) | 6.45.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [aws_eip.nat](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/eip) | resource |
| [aws_flow_log.this](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/flow_log) | resource |
| [aws_internet_gateway.edge](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/internet_gateway) | resource |
| [aws_nat_gateway.this](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/nat_gateway) | resource |
| [aws_route.internet](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/route) | resource |
| [aws_route.nat](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/route) | resource |
| [aws_route_table.tier](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/route_table) | resource |
| [aws_route_table_association.tier](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/route_table_association) | resource |
| [aws_security_group.endpoints](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/security_group) | resource |
| [aws_subnet.tier](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/subnet) | resource |
| [aws_vpc.this](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/vpc) | resource |
| [aws_vpc_endpoint.api](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/vpc_endpoint) | resource |
| [aws_vpc_endpoint.s3](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/vpc_endpoint) | resource |
| [aws_vpc_security_group_ingress_rule.tls](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/vpc_security_group_ingress_rule) | resource |
| [aws_region.current](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/data-sources/region) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_cidr"></a> [cidr](#input\_cidr) | Non-overlapping private /16 | `string` | `"10.20.0.0/16"` | no |
| <a name="input_flow_log_bucket_arn"></a> [flow\_log\_bucket\_arn](#input\_flow\_log\_bucket\_arn) | S3 destination ARN, required for production example | `string` | `null` | no |
| <a name="input_interface_endpoints"></a> [interface\_endpoints](#input\_interface\_endpoints) | Optional service suffixes e.g. ecr.api, ecr.dkr, logs, sts, eks-auth | `set(string)` | `[]` | no |
| <a name="input_name"></a> [name](#input\_name) | Stable resource identifier | `string` | n/a | yes |
| <a name="input_nat_mode"></a> [nat\_mode](#input\_nat\_mode) | single, per\_az or none | `string` | `"per_az"` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Additional resource tags | `map(string)` | `{}` | no |
| <a name="input_zones"></a> [zones](#input\_zones) | Ordered list of 2-3 AZs | `list(string)` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_app_subnets"></a> [app\_subnets](#output\_app\_subnets) | App subnets |
| <a name="output_db_subnets"></a> [db\_subnets](#output\_db\_subnets) | Db subnets |
| <a name="output_edge_subnets"></a> [edge\_subnets](#output\_edge\_subnets) | Edge subnets |
| <a name="output_vpc_id"></a> [vpc\_id](#output\_vpc\_id) | Vpc id |
<!-- END_TF_DOCS -->
