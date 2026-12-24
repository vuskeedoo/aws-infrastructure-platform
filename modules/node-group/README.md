# EKS managed node group

Select one owner of desired capacity. For scheduled groups set one cron event per change. For Cluster Autoscaler select external_scaler. Switching owners changes the resource address and requires a reviewed state move or rolling replacement. Keep controllers off groups that scale to zero.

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
| [aws_autoscaling_schedule.window](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/autoscaling_schedule) | resource |
| [aws_eks_node_group.dynamic_size](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/eks_node_group) | resource |
| [aws_eks_node_group.fixed](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/eks_node_group) | resource |
| [aws_launch_template.node](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/launch_template) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_cluster"></a> [cluster](#input\_cluster) | EKS name | `string` | n/a | yes |
| <a name="input_kms_key_arn"></a> [kms\_key\_arn](#input\_kms\_key\_arn) | Optional EBS key | `string` | `null` | no |
| <a name="input_name"></a> [name](#input\_name) | Stable resource identifier | `string` | n/a | yes |
| <a name="input_role_arn"></a> [role\_arn](#input\_role\_arn) | Node role | `string` | n/a | yes |
| <a name="input_settings"></a> [settings](#input\_settings) | Instance choices, scaling and optional schedules | <pre>object({<br/>    instance_types = list(string)<br/>    capacity_type  = optional(string, "ON_DEMAND")<br/>    ami_type       = optional(string, "AL2023_x86_64_STANDARD")<br/>    disk_size      = optional(number, 50)<br/><br/>    min_size     = number<br/>    max_size     = number<br/>    desired_size = number<br/><br/>    labels = optional(map(string), {})<br/>    taints = optional(list(object({<br/>      key    = string<br/>      value  = string<br/>      effect = string<br/>    })), [])<br/><br/>    max_unavailable = optional(number, 1)<br/>    schedules = optional(map(object({<br/>      cron     = string<br/>      desired  = number<br/>      timezone = string<br/>    })), {})<br/>    external_scaler = optional(bool, false)<br/>  })</pre> | n/a | yes |
| <a name="input_subnet_ids"></a> [subnet\_ids](#input\_subnet\_ids) | Private subnet IDs across availability zones | `list(string)` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Additional resource tags | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_arn"></a> [arn](#output\_arn) | Arn |
<!-- END_TF_DOCS -->
