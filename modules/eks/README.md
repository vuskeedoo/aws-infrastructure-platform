# EKS

Supply private subnets from an existing VPC or the companion module. Only the named admin gets bootstrap administration. Other role access is namespace scoped. Pod Identity binds applications to separate roles. Pin tested EKS and add-on versions per region.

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
| <a name="module_group"></a> [group](#module\_group) | ../node-group | n/a |

## Resources

| Name | Type |
| ---- | ---- |
| [aws_cloudwatch_log_group.control](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/cloudwatch_log_group) | resource |
| [aws_eks_access_entry.admin](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/eks_access_entry) | resource |
| [aws_eks_access_entry.member](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/eks_access_entry) | resource |
| [aws_eks_access_policy_association.admin](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/eks_access_policy_association) | resource |
| [aws_eks_access_policy_association.member](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/eks_access_policy_association) | resource |
| [aws_eks_addon.bootstrap](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/eks_addon) | resource |
| [aws_eks_addon.service](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/eks_addon) | resource |
| [aws_eks_cluster.this](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/eks_cluster) | resource |
| [aws_eks_pod_identity_association.binding](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/eks_pod_identity_association) | resource |
| [aws_iam_role.cni](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/iam_role) | resource |
| [aws_iam_role.control](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/iam_role) | resource |
| [aws_iam_role.nodes](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/iam_role) | resource |
| [aws_iam_role_policy_attachment.cni](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/iam_role_policy_attachment) | resource |
| [aws_iam_role_policy_attachment.control](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/iam_role_policy_attachment) | resource |
| [aws_iam_role_policy_attachment.nodes](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/iam_role_policy_attachment) | resource |
| [aws_kms_key.secrets](https://registry.terraform.io/providers/hashicorp/aws/6.45.0/docs/resources/kms_key) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_access"></a> [access](#input\_access) | Scoped role bindings | <pre>map(object({<br/>    role_arn   = string<br/>    namespaces = list(string)<br/>    edit       = optional(bool, false)<br/>  }))</pre> | `{}` | no |
| <a name="input_addons"></a> [addons](#input\_addons) | Add-on names and optional release versions | `map(string)` | <pre>{<br/>  "coredns": null,<br/>  "eks-pod-identity-agent": null,<br/>  "kube-proxy": null,<br/>  "metrics-server": null,<br/>  "vpc-cni": null<br/>}</pre> | no |
| <a name="input_admin_role_arn"></a> [admin\_role\_arn](#input\_admin\_role\_arn) | Pre-existing platform administrator role | `string` | n/a | yes |
| <a name="input_kms_key_arn"></a> [kms\_key\_arn](#input\_kms\_key\_arn) | Optional customer KMS key with appropriate grants | `string` | `null` | no |
| <a name="input_kubernetes_version"></a> [kubernetes\_version](#input\_kubernetes\_version) | Supported EKS minor version | `string` | `"1.35"` | no |
| <a name="input_name"></a> [name](#input\_name) | Stable resource identifier | `string` | n/a | yes |
| <a name="input_node_groups"></a> [node\_groups](#input\_node\_groups) | Named managed node groups | <pre>map(object({<br/>    instance_types = list(string)<br/>    capacity_type  = optional(string, "ON_DEMAND")<br/>    ami_type       = optional(string, "AL2023_x86_64_STANDARD")<br/>    disk_size      = optional(number, 50)<br/><br/>    min_size     = number<br/>    max_size     = number<br/>    desired_size = number<br/><br/>    labels = optional(map(string), {})<br/>    taints = optional(list(object({<br/>      key    = string<br/>      value  = string<br/>      effect = string<br/>    })), [])<br/><br/>    max_unavailable = optional(number, 1)<br/>    schedules = optional(map(object({<br/>      cron     = string<br/>      desired  = number<br/>      timezone = string<br/>    })), {})<br/>    external_scaler = optional(bool, false)<br/>  }))</pre> | <pre>{<br/>  "system": {<br/>    "desired_size": 2,<br/>    "instance_types": [<br/>      "m6i.large",<br/>      "m6a.large"<br/>    ],<br/>    "labels": {<br/>      "workload": "system"<br/>    },<br/>    "max_size": 4,<br/>    "min_size": 2<br/>  }<br/>}</pre> | no |
| <a name="input_pod_roles"></a> [pod\_roles](#input\_pod\_roles) | Workload identities | <pre>map(object({<br/>    namespace       = string<br/>    service_account = string<br/>    role_arn        = string<br/>  }))</pre> | `{}` | no |
| <a name="input_public_cidrs"></a> [public\_cidrs](#input\_public\_cidrs) | Explicit operator CIDRs, empty keeps private access only | `list(string)` | `[]` | no |
| <a name="input_subnet_ids"></a> [subnet\_ids](#input\_subnet\_ids) | Private subnet IDs across availability zones | `list(string)` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Additional resource tags | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_cluster_name"></a> [cluster\_name](#output\_cluster\_name) | Cluster name |
| <a name="output_cluster_security_group_id"></a> [cluster\_security\_group\_id](#output\_cluster\_security\_group\_id) | Cluster security group id |
| <a name="output_endpoint"></a> [endpoint](#output\_endpoint) | Endpoint |
| <a name="output_group_names"></a> [group\_names](#output\_group\_names) | Group names |
| <a name="output_node_role_arn"></a> [node\_role\_arn](#output\_node\_role\_arn) | Node role arn |
| <a name="output_node_role_name"></a> [node\_role\_name](#output\_node\_role\_name) | Node role name |
<!-- END_TF_DOCS -->
