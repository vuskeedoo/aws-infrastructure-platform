# Database Monitoring

Per-instance alarms. For Aurora pass the writer or reader instance name. Supply a working topic with a confirmed subscriber. Tune thresholds from sustained load.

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
| [aws_cloudwatch_metric_alarm.db](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/cloudwatch_metric_alarm) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_identifier"></a> [identifier](#input\_identifier) | RDS instance identifier | `string` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Additional resource tags | `map(string)` | `{}` | no |
| <a name="input_thresholds"></a> [thresholds](#input\_thresholds) | Metric alarm thresholds | `map(number)` | <pre>{<br/>  "CPUUtilization": 85,<br/>  "DatabaseConnections": 400,<br/>  "FreeableMemory": 536870912,<br/>  "ReadLatency": 0.05,<br/>  "WriteLatency": 0.05<br/>}</pre> | no |
| <a name="input_topic_arn"></a> [topic\_arn](#input\_topic\_arn) | Notification topic ARN | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_alarms"></a> [alarms](#output\_alarms) | Alarms |
<!-- END_TF_DOCS -->
