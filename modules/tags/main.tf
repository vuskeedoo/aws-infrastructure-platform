locals {
  policy   = yamldecode(file(coalesce(var.policy, "${path.module}/../../config/tags/defaults.yaml")))
  defaults = local.policy.default_tags
  result   = merge(var.context, var.extra, local.defaults)
}

resource "terraform_data" "validate" {
  input = local.result

  lifecycle {
    precondition {
      condition = (
        alltrue([for k in local.policy.required_tags : try(trimspace(local.result[k]) != "", false)]) &&
        contains(["dev", "stage", "prod", "sandbox", "shared"], lookup(local.result, "Environment", ""))
      )
      error_message = "Provide every required tag and a valid environment."
    }

    precondition {
      condition = (
        length(setintersection(toset(keys(local.defaults)), toset(keys(merge(var.context, var.extra))))) == 0 &&
        length(setintersection(toset(local.policy.required_tags), toset(keys(var.extra)))) == 0
      )
      error_message = "Do not override organizational or mandatory tags."
    }
  }
}
