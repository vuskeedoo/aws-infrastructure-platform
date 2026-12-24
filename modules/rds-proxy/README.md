# RDS Proxy

Use a separate application user secret. Require TLS and IAM client authentication. Grant clients rds-db:connect against the proxy resource ID. Long-lived proxy connections prevent serverless auto-pause.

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
| [aws_db_proxy.this](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/db_proxy) | resource |
| [aws_db_proxy_default_target_group.this](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/db_proxy_default_target_group) | resource |
| [aws_db_proxy_target.db](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/db_proxy_target) | resource |
| [aws_iam_role.proxy](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/iam_role) | resource |
| [aws_iam_role_policy.read](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/iam_role_policy) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_cluster"></a> [cluster](#input\_cluster) | Cluster target instead of an instance | `bool` | `true` | no |
| <a name="input_engine"></a> [engine](#input\_engine) | postgres or mysql | `string` | `"postgres"` | no |
| <a name="input_idle_timeout"></a> [idle\_timeout](#input\_idle\_timeout) | Idle client timeout in seconds | `number` | `900` | no |
| <a name="input_key_arn"></a> [key\_arn](#input\_key\_arn) | KMS key used by the application secret | `string` | `null` | no |
| <a name="input_max_connections_percent"></a> [max\_connections\_percent](#input\_max\_connections\_percent) | Proxy pool share of max\_connections | `number` | `75` | no |
| <a name="input_name"></a> [name](#input\_name) | Stable resource identifier | `string` | n/a | yes |
| <a name="input_secret_arn"></a> [secret\_arn](#input\_secret\_arn) | Application user secret, never the admin secret | `string` | n/a | yes |
| <a name="input_security_groups"></a> [security\_groups](#input\_security\_groups) | Database security group IDs | `list(string)` | n/a | yes |
| <a name="input_subnet_ids"></a> [subnet\_ids](#input\_subnet\_ids) | Private subnet IDs across availability zones | `list(string)` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Additional resource tags | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_endpoint"></a> [endpoint](#output\_endpoint) | Endpoint |
<!-- END_TF_DOCS -->
