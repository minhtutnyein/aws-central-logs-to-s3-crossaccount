######################################################
# HCP Provider Variables
######################################################

variable "hcp_project_id" {
  description = "hcp project id"
  type        = string
  default     = ""
}

variable "hcp_client_id" {
  description = "hcp client id"
  type        = string
  default     = ""
}

variable "hcp_client_secret" {
  description = "hcp client secret"
  type        = string
  default     = ""
}

######################################################
# HCP HVN Variables
######################################################

variable "hvn_id" {
  description = "The ID of the HCP HVN"
  type        = string
  default     = "main-hvn"
}

variable "cloud_provider" {
  description = "The cloud provider for the HCP HVN"
  type        = string
  default     = "aws"
  validation {
    condition     = contains(["aws", "azure"], var.cloud_provider)
    error_message = "Cloud provider must be either 'aws' or 'azure'."
  }
}

variable "region" {
  description = "The region for the HCP HVN"
  type        = string
  default     = "ap-southeast-1"
}

variable "hvn_cidr_block" {
  description = "The CIDR block for the HCP HVN"
  type        = string
  default     = "172.25.16.0/20"
}

######################################################
# HCP Vault Cluster Variables
######################################################

variable "cluster_id" {
  description = "The ID of the HCP Vault cluster"
  type        = string
  default     = "aws-hcp-vault-cluster"
}

variable "tier" {
  description = "Tier of the HCP Vault cluster. Valid options for tiers (starter_small is deprecated)"
  type        = string
  default     = "dev"
  validation {
    condition = contains([
      "dev",
      "standard_small",
      "standard_medium",
      "standard_large",
      "plus_small",
      "plus_medium",
      "plus_large"
    ], var.tier)
    error_message = "Tier must be one of: dev, standard_small, standard_medium, standard_large, plus_small, plus_medium, plus_large. Note: starter_small is deprecated."
  }
}

variable "public_endpoint" {
  description = "Whether to enable public endpoint for the Vault cluster"
  type        = bool
  default     = true
}

######################################################
# Packer Variables
######################################################

variable "packer_bucket_name" {
  description = "HCP Packer Registry Bucket Name for EC2 instances AMI"
  default     = ""
}

variable "packer_bucket_channel" {
  description = "HCP Packer Registry Bucket Channel for EC2 instances AMI"
  default     = ""
}

######################################################
# Common AWS Variables
######################################################

variable "instance_type" {
  description = "Specifies the AWS instance type."
  default     = "t2.micro"
}

variable "vault_ami_id" {
  type    = string
  default = ""
}

variable "ami_aws_region" {
  description = "AWS region to access AMI"
  type        = string
  default     = ""
}

variable "ami_aws_profile" {
  description = "AWS CLI profile to use for authentication"
  type        = string
  default     = ""
}

######################################################
# Frontend AWS Variables
######################################################
variable "frontend_aws_region" {
  description = "AWS region to deploy resources"
  type        = string
  default     = ""
}

variable "frontend_aws_profile" {
  description = "AWS CLI profile to use for authentication"
  type        = string
  default     = ""
}

# variable "frontend_account_id" {
#   type    = string
#   default = ""
# }
#############################################################
# Frontend VPC Variables
#############################################################

variable "frontend_vpc_address_space" {
  description = "The CIDR block for the frontend VPC."
  default     = "10.0.0.0/16"
}

variable "frontend_prefix" {
  description = "The prefix for the frontend resources."
  default     = "frontend"
}

variable "frontend_environment" {
  description = "The environment for the frontend resources."
  default     = "development"
}

variable "frontend_public_subnet_cidr" {
  description = "The CIDR block for the frontend public subnets."
  default     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
}

variable "frontend_private_subnet_cidr" {
  description = "The CIDR block for the frontend private subnets."
  default     = ["10.0.253.0/24", "10.0.254.0/24", "10.0.255.0/24"]
}

######################################################
# Backend AWS Variables
######################################################
variable "backend_aws_region" {
  description = "AWS region to deploy resources"
  type        = string
  default     = ""
}

variable "backend_aws_profile" {
  description = "AWS CLI profile to use for authentication"
  type        = string
  default     = ""
}

#############################################################
# Backend VPC Variables
#############################################################

variable "backend_vpc_address_space" {
  description = "The CIDR block for the frontend VPC."
  default     = "172.16.0.0/16"
}

variable "backend_prefix" {
  description = "The prefix for the frontend resources."
  default     = "backend"
}

variable "backend_environment" {
  description = "The environment for the frontend resources."
  default     = "staging"
}

variable "backend_public_subnet_cidr" {
  description = "The CIDR block for the frontend public subnets."
  default     = ["172.16.1.0/24", "172.16.2.0/24", "172.16.3.0/24"]
}

variable "backend_private_subnet_cidr" {
  description = "The CIDR block for the frontend private subnets."
  default     = ["172.16.253.0/24", "172.16.254.0/24", "172.16.255.0/24"]
}

######################################################
# S3 Variables
######################################################
# variable "enable_s3_gateway_endpoint" {
#   description = "Enable S3 Gateway Endpoint in VPCs"
#   type        = bool
#   default     = true
# }

# variable "enable_s3_interface_endpoint" {
#   description = "Enable S3 Interface Endpoint in VPCs"
#   type        = bool
#   default     = false
# }

# variable "s3_interface_private_dns_enabled" {
#   description = "Enable Private DNS for S3 Interface Endpoint"
#   type        = bool
#   default     = false 
# }

# variable "s3_interface_dns_only_for_inbound" {
#   description = "Configure S3 Interface Endpoint DNS only for inbound requests"
#   type        = bool
#   default     = false 
# }
# variable "enable_cloudwatch_logs_endpoint" {
#   description = "Enable CloudWatch Logs Interface Endpoint in VPCs"
#   type        = bool
#   default     = true
# }

# variable "log_group_name" {
#   description = "CloudWatch Log Group name for SSM Session Manager logs"
#   type        = string
#   default     = "/aws/ssm/SessionManagerLogs"
# }

# variable "cw_logs_bucket_name" {
#   description = "S3 bucket name in destination account to store CloudWatch Logs (via Firehose)"
#   type        = string
# }

# variable "instance_role_name" {
#   description = "Name of the EC2 instance IAM role (instance profile) to attach SSM CloudWatch logging policy to in the source account. Leave empty to skip automatic attachment."
#   type        = string
#   default     = ""
# }

# variable "force_destroy_bucket" {
#   description = "Whether to force destroy the S3 bucket (useful for teardown)"
#   type        = bool
#   default     = false
# }

# variable "firehose_buffer_size_mb" {
#   description = "Buffer size in MB for Kinesis Firehose S3 buffering"
#   type        = number
#   default     = 5
# }

# variable "firehose_buffer_interval_seconds" {
#   description = "Buffer interval in seconds for Kinesis Firehose S3 buffering"
#   type        = number
#   default     = 300
# }
