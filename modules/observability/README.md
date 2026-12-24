# Observability

CloudWatch Observability for EKS EC2 nodes using Pod Identity, with retained application, performance, host and data plane streams. The event collector in GitOps writes to stdout. Application Signals stays off to avoid duplicate tracing. Add subscriptions to the encrypted topic. Import Grafana JSON under dashboards/.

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
| [aws_cloudwatch_log_group.containers](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/cloudwatch_log_group) | resource |
| [aws_cloudwatch_log_metric_filter.events](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/cloudwatch_log_metric_filter) | resource |
| [aws_cloudwatch_metric_alarm.cluster](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/cloudwatch_metric_alarm) | resource |
| [aws_eks_addon.insights](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/eks_addon) | resource |
| [aws_iam_role.collector](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/iam_role) | resource |
| [aws_iam_role_policy_attachment.collector](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/iam_role_policy_attachment) | resource |
| [aws_sns_topic.alerts](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/sns_topic) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_addon_version"></a> [addon\_version](#input\_addon\_version) | Validated add-on version | `string` | `null` | no |
| <a name="input_cluster"></a> [cluster](#input\_cluster) | EKS cluster name | `string` | n/a | yes |
| <a name="input_kms_key_arn"></a> [kms\_key\_arn](#input\_kms\_key\_arn) | Optional Logs customer key | `string` | `null` | no |
| <a name="input_retention"></a> [retention](#input\_retention) | Log retention in days | `number` | `30` | no |
| <a name="input_sns_key_arn"></a> [sns\_key\_arn](#input\_sns\_key\_arn) | Customer-managed key permitting CloudWatch alarms to publish encrypted notifications | `string` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Additional resource tags | `map(string)` | `{}` | no |
| <a name="input_thresholds"></a> [thresholds](#input\_thresholds) | Percent thresholds | `map(number)` | <pre>{<br/>  "node_cpu_utilization": 85,<br/>  "node_memory_utilization": 90<br/>}</pre> | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_log_groups"></a> [log\_groups](#output\_log\_groups) | Log groups |
| <a name="output_topic_arn"></a> [topic\_arn](#output\_topic\_arn) | Topic arn |
<!-- END_TF_DOCS -->
