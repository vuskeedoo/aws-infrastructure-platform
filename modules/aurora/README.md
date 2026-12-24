# Aurora

Provisioned or Serverless v2. Set a supported engine version before enabling zero ACUs. Each serverless instance has the same range. Provision a reader in a different zone for production. Recheck limits after a provider upgrade.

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
| [aws_rds_cluster.this](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/rds_cluster) | resource |
| [aws_rds_cluster_instance.member](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/rds_cluster_instance) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_engine"></a> [engine](#input\_engine) | postgres or mysql | `string` | `"postgres"` | no |
| <a name="input_engine_version"></a> [engine\_version](#input\_engine\_version) | Supported version for the selected engine | `string` | `null` | no |
| <a name="input_instance_class"></a> [instance\_class](#input\_instance\_class) | Compute class | `string` | `"db.r6g.large"` | no |
| <a name="input_instance_count"></a> [instance\_count](#input\_instance\_count) | Writer plus readers | `number` | `2` | no |
| <a name="input_kms_key_arn"></a> [kms\_key\_arn](#input\_kms\_key\_arn) | Storage key ARN or null for AWS managed key | `string` | `null` | no |
| <a name="input_maintenance_window"></a> [maintenance\_window](#input\_maintenance\_window) | UTC maintenance window | `string` | `"sun:05:00-sun:06:00"` | no |
| <a name="input_monitoring_role_arn"></a> [monitoring\_role\_arn](#input\_monitoring\_role\_arn) | Optional Enhanced Monitoring role | `string` | `null` | no |
| <a name="input_name"></a> [name](#input\_name) | Stable resource identifier | `string` | n/a | yes |
| <a name="input_parameter_group"></a> [parameter\_group](#input\_parameter\_group) | Engine-compatible custom parameter group for TLS and logs | `string` | `null` | no |
| <a name="input_protect"></a> [protect](#input\_protect) | Protect deletion and require a final snapshot | `bool` | `true` | no |
| <a name="input_restore_source"></a> [restore\_source](#input\_restore\_source) | Restore latest restorable time from this identifier | `string` | `null` | no |
| <a name="input_retention"></a> [retention](#input\_retention) | Backup retention in days | `number` | `7` | no |
| <a name="input_security_groups"></a> [security\_groups](#input\_security\_groups) | Database security group IDs | `list(string)` | n/a | yes |
| <a name="input_serverless"></a> [serverless](#input\_serverless) | Opt in after verifying engine, platform and region | <pre>object({<br/>    min           = number<br/>    max           = number<br/>    idle_seconds  = optional(number, 1800)<br/>    supports_zero = optional(bool, false)<br/>  })</pre> | `null` | no |
| <a name="input_snapshot_id"></a> [snapshot\_id](#input\_snapshot\_id) | Optional restore snapshot | `string` | `null` | no |
| <a name="input_subnet_group"></a> [subnet\_group](#input\_subnet\_group) | Private subnet group name | `string` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Additional resource tags | `map(string)` | `{}` | no |
| <a name="input_zones"></a> [zones](#input\_zones) | Availability zones for instance placement | `list(string)` | `[]` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_endpoint"></a> [endpoint](#output\_endpoint) | Endpoint |
| <a name="output_reader_endpoint"></a> [reader\_endpoint](#output\_reader\_endpoint) | Reader endpoint |
| <a name="output_resource_id"></a> [resource\_id](#output\_resource\_id) | Resource id |
| <a name="output_secret_arn"></a> [secret\_arn](#output\_secret\_arn) | Secret arn |
<!-- END_TF_DOCS -->
