# Karpenter

Install the upstream CRDs and controller from a runner with private cluster access, after EKS. Apply GitOps NodeClasses and NodePools separately. The controller runs only on system nodes. The AWS controller policy documents are pinned with attribution under iam/.

From this directory run `terraform init -backend=false`, then `terraform test`. The tests check configuration with simulated inputs. See [examples](../../examples) for usage.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.11, < 2.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | = 6.45.0 |
| <a name="requirement_helm"></a> [helm](#requirement\_helm) | = 3.1.1 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_aws"></a> [aws](#provider\_aws) | 6.45.0 |
| <a name="provider_helm"></a> [helm](#provider\_helm) | 3.1.1 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [aws_cloudwatch_event_rule.notice](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/cloudwatch_event_rule) | resource |
| [aws_cloudwatch_event_target.queue](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/cloudwatch_event_target) | resource |
| [aws_eks_access_entry.worker](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/eks_access_entry) | resource |
| [aws_eks_pod_identity_association.controller](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/eks_pod_identity_association) | resource |
| [aws_iam_policy.controller](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/iam_policy) | resource |
| [aws_iam_role.controller](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/iam_role) | resource |
| [aws_iam_role.node](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/iam_role) | resource |
| [aws_iam_role_policy_attachment.controller](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/iam_role_policy_attachment) | resource |
| [aws_iam_role_policy_attachment.node](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/iam_role_policy_attachment) | resource |
| [aws_sqs_queue.notice](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/sqs_queue) | resource |
| [aws_sqs_queue_policy.notice](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/sqs_queue_policy) | resource |
| [helm_release.controller](https://registry.terraform.io/providers/hashicorp/helm/3.1.1/docs/resources/release) | resource |
| [helm_release.crds](https://registry.terraform.io/providers/hashicorp/helm/3.1.1/docs/resources/release) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/data-sources/caller_identity) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/data-sources/partition) | data source |
| [aws_region.current](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/data-sources/region) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_chart_version"></a> [chart\_version](#input\_chart\_version) | Matching chart and CRD version | `string` | `"1.15.5"` | no |
| <a name="input_cluster"></a> [cluster](#input\_cluster) | Existing EKS name | `string` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Additional resource tags | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_interruption_queue"></a> [interruption\_queue](#output\_interruption\_queue) | Interruption queue |
| <a name="output_worker_role"></a> [worker\_role](#output\_worker\_role) | Worker role |
<!-- END_TF_DOCS -->
