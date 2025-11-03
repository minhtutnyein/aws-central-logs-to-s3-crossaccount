# provider.tf

#############################################################
# HCP Provider
#############################################################

provider "hcp" {
  project_id    = var.hcp_project_id
  client_id     = var.hcp_client_id
  client_secret = var.hcp_client_secret
}

#############################################################
# Default AWS Provider (Backend)
# This is used when no provider alias is specified
#############################################################

provider "aws" {
  region  = var.backend_aws_region
  profile = var.backend_aws_profile

  default_tags {
    tags = {
      ManagedBy   = "Terraform"
      Environment = var.backend_environment
      Project     = "Backend"
    }
  }
}

#############################################################
# Frontend Provider (Aliased)
#############################################################

provider "aws" {
  alias   = "frontend"
  region  = var.frontend_aws_region
  profile = var.frontend_aws_profile

  default_tags {
    tags = {
      ManagedBy   = "Terraform"
      Environment = var.frontend_environment
      Project     = "Frontend"
    }
  }
}

#############################################################
# Backend Provider (Aliased - for explicit use)
#############################################################

provider "aws" {
  alias   = "backend"
  region  = var.backend_aws_region
  profile = var.backend_aws_profile

  default_tags {
    tags = {
      ManagedBy   = "Terraform"
      Environment = var.backend_environment
      Project     = "Backend"
    }
  }
}

#############################################################
# AMI Provider (Aliased)
#############################################################

provider "aws" {
  alias   = "ami"
  region  = var.ami_aws_region
  profile = var.ami_aws_profile

  default_tags {
    tags = {
      ManagedBy   = "Terraform"
      Environment = var.backend_environment
      Project     = "AMI"
    }
  }
}

# provider "aws" {
#   alias   = "dest_in_source_region"
#   region  = var.frontend_aws_region
#   profile = var.ami_aws_profile
# }