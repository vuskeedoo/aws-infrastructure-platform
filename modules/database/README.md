# Database

Entry point with mandatory TLS, security-group-only ingress and environment-specific backup protection. Supply DB subnets without public routes and distinct AZ names in the same order. Direct database modules expose restore operations. Use a separate secret for a proxy.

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

| Name | Source | Version |
| ---- | ------ | ------- |
| <a name="module_aurora"></a> [aurora](#module\_aurora) | ../aurora | n/a |
| <a name="module_proxy"></a> [proxy](#module\_proxy) | ../rds-proxy | n/a |
| <a name="module_rds"></a> [rds](#module\_rds) | ../rds | n/a |

## Resources

| Name | Type |
| ---- | ---- |
| [aws_db_parameter_group.tls](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/db_parameter_group) | resource |
| [aws_db_subnet_group.this](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/db_subnet_group) | resource |
| [aws_rds_cluster_parameter_group.tls](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/rds_cluster_parameter_group) | resource |
| [aws_security_group.db](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/security_group) | resource |
| [aws_vpc_security_group_egress_rule.proxy](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/vpc_security_group_egress_rule) | resource |
| [aws_vpc_security_group_ingress_rule.client](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/vpc_security_group_ingress_rule) | resource |
| [aws_vpc_security_group_ingress_rule.proxy](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/vpc_security_group_ingress_rule) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_client_security_groups"></a> [client\_security\_groups](#input\_client\_security\_groups) | Allowed client security group IDs | `list(string)` | `[]` | no |
| <a name="input_deployment_type"></a> [deployment\_type](#input\_deployment\_type) | rds or aurora | `string` | `"rds"` | no |
| <a name="input_engine"></a> [engine](#input\_engine) | postgres or mysql | `string` | `"postgres"` | no |
| <a name="input_engine_version"></a> [engine\_version](#input\_engine\_version) | Engine release to use | `string` | n/a | yes |
| <a name="input_environment"></a> [environment](#input\_environment) | dev, stage or prod | `string` | n/a | yes |
| <a name="input_family"></a> [family](#input\_family) | Parameter group family matching engine major and topology | `string` | n/a | yes |
| <a name="input_instance_class"></a> [instance\_class](#input\_instance\_class) | Provisioned class | `string` | `"db.r6g.large"` | no |
| <a name="input_instance_count"></a> [instance\_count](#input\_instance\_count) | Number of Aurora instances | `number` | `2` | no |
| <a name="input_kms_key_arn"></a> [kms\_key\_arn](#input\_kms\_key\_arn) | Optional KMS encryption key | `string` | `null` | no |
| <a name="input_monitoring_role_arn"></a> [monitoring\_role\_arn](#input\_monitoring\_role\_arn) | Optional Enhanced Monitoring role | `string` | `null` | no |
| <a name="input_name"></a> [name](#input\_name) | Stable resource identifier | `string` | n/a | yes |
| <a name="input_proxy_secret_arn"></a> [proxy\_secret\_arn](#input\_proxy\_secret\_arn) | Enable proxy using a separate application secret | `string` | `null` | no |
| <a name="input_serverless"></a> [serverless](#input\_serverless) | Optional Aurora capacity | <pre>object({<br/>    min           = number<br/>    max           = number<br/>    idle_seconds  = optional(number, 1800)<br/>    supports_zero = optional(bool, false)<br/>  })</pre> | `null` | no |
| <a name="input_subnet_ids"></a> [subnet\_ids](#input\_subnet\_ids) | Private subnet IDs across availability zones | `list(string)` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Additional resource tags | `map(string)` | `{}` | no |
| <a name="input_topology"></a> [topology](#input\_topology) | RDS single, standby or cluster | `string` | `"standby"` | no |
| <a name="input_vpc_id"></a> [vpc\_id](#input\_vpc\_id) | Existing VPC ID | `string` | n/a | yes |
| <a name="input_zones"></a> [zones](#input\_zones) | Zones in subnet order | `list(string)` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_endpoint"></a> [endpoint](#output\_endpoint) | Endpoint |
| <a name="output_resource_id"></a> [resource\_id](#output\_resource\_id) | Resource id |
| <a name="output_secret_arn"></a> [secret\_arn](#output\_secret\_arn) | Secret arn |
<!-- END_TF_DOCS -->
