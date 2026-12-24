terraform {
  required_version = ">= 1.11, < 2.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "= 6.45.0"
    }

    helm = {
      source  = "hashicorp/helm"
      version = "= 3.1.1"
    }
  }
}
