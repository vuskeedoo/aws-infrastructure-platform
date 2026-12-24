run "missing_required" {
  command = plan

  variables {
    context = {}
  }

  expect_failures = [terraform_data.validate]
}

run "protected" {
  command = plan

  variables {
    context = {
      "Environment"        = "dev"
      "Application"        = "dev"
      "Team"               = "dev"
      "CostCenter"         = "dev"
      "Owner"              = "dev"
      "Project"            = "dev"
      "Criticality"        = "dev"
      "DataClassification" = "dev"
    }

    extra = { "Company" = "other" }
  }

  expect_failures = [terraform_data.validate]
}

run "defaults" {
  command = plan

  variables {
    context = {
      "Environment"        = "dev"
      "Application"        = "dev"
      "Team"               = "dev"
      "CostCenter"         = "dev"
      "Owner"              = "dev"
      "Project"            = "dev"
      "Criticality"        = "dev"
      "DataClassification" = "dev"
    }
  }

  assert {
    condition     = output.default_tags.ManagedBy == "terraform"
    error_message = "Unexpected tag"
  }
}
