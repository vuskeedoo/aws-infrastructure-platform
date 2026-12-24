# Tags

Combine centrally managed tags with a workload map. Reserved keys cannot be overwritten. Pass this output into each provider and propagate to launch templates and NodeClasses.

From this directory run `terraform init -backend=false`, then `terraform test`. The tests check configuration with simulated inputs. See [examples](../../examples) for usage.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.11, < 2.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_terraform"></a> [terraform](#provider\_terraform) | n/a |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [terraform_data.validate](https://registry.terraform.io/providers/hashicorp/terraform/latest/docs/resources/data) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_context"></a> [context](#input\_context) | Workload tag values | `map(string)` | n/a | yes |
| <a name="input_extra"></a> [extra](#input\_extra) | Additional non-reserved resource tags | `map(string)` | `{}` | no |
| <a name="input_policy"></a> [policy](#input\_policy) | Override the default tag YAML path | `string` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_cost_allocation_tags"></a> [cost\_allocation\_tags](#output\_cost\_allocation\_tags) | Cost allocation tags |
| <a name="output_default_tags"></a> [default\_tags](#output\_default\_tags) | Default tags |
<!-- END_TF_DOCS -->
