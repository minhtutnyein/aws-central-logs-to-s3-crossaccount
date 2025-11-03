terraform {
  required_version = ">= 1.6.0"

  required_providers {
    hcp = {
      source  = "hashicorp/hcp"
      version = ">= 0.87.0"
    }
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}