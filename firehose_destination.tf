/*
  Destination account resources:
  - KMS keys for S3 encryption (frontend & backend)
  - S3 buckets to store CloudWatch logs (frontend & backend)
  - IAM roles for Firehose to write to S3 and use KMS (frontend & backend)
  - Kinesis Firehose delivery streams (S3 destination) (frontend & backend)
  - IAM roles (logs->firehose) that CloudWatch Logs service will assume (cross-account) to deliver to Firehose

  NOTE: This file assumes it will be applied against the destination account provider (alias specified when using resources).
*/

// Provider for destination account in the FRONTEND region (where CloudWatch logs exist)
provider "aws" {
  alias   = "frontend_dest_in_source_region"
  region  = var.frontend_aws_region
  profile = var.ami_aws_profile

  default_tags {
    tags = {
      ManagedBy   = "Terraform"
      Environment = "${var.frontend_environment}"
      Project     = "CentralizedCloudWatchLogs"
    }
  }
}

// Provider for destination account in the BACKEND region (where CloudWatch logs exist)
provider "aws" {
  alias   = "backend_dest_in_source_region"
  region  = var.backend_aws_region
  profile = var.ami_aws_profile

  default_tags {
    tags = {
      ManagedBy   = "Terraform"
      Environment = "${var.backend_environment}"
      Project     = "CentralizedCloudWatchLogs"
    }
  }
}

######################################################
# FRONTEND DESTINATION RESOURCES
######################################################
resource "aws_kms_key" "frontend_firehose_dest_key" {
  provider                = aws.ami
  description             = "KMS key used by Firehose to encrypt S3 objects for CloudWatch Logs export (Frontend)"
  deletion_window_in_days = 30

  tags = {
    Name = "${var.frontend_prefix}firehose-dest-kms"
  }
}

resource "aws_kms_alias" "frontend_firehose_dest_alias" {
  provider      = aws.ami
  name          = "alias/frontend-firehose-dest-key"
  target_key_id = aws_kms_key.frontend_firehose_dest_key.key_id
}

resource "aws_s3_bucket" "frontend_cw_logs_bucket" {
  provider      = aws.ami
  count         = var.create_bucket ? 1 : 0
  bucket        = var.frontend_cw_logs_bucket_name
  force_destroy = var.force_destroy_bucket

  tags = {
    Name = "${var.frontend_prefix}cw-logs-bucket"
  }
}

data "aws_s3_bucket" "frontend_existing" {
  provider = aws.ami
  count    = var.create_bucket ? 0 : 1
  bucket   = var.frontend_cw_logs_bucket_name
}

######################################################
# BACKEND DESTINATION RESOURCES
######################################################
resource "aws_kms_key" "backend_firehose_dest_key" {
  provider                = aws.ami
  description             = "KMS key used by Firehose to encrypt S3 objects for CloudWatch Logs export (Backend)"
  deletion_window_in_days = 30

  tags = {
    Name = "${var.backend_prefix}firehose-dest-kms"
  }
}

resource "aws_kms_alias" "backend_firehose_dest_alias" {
  provider      = aws.ami
  name          = "alias/backend-firehose-dest-key"
  target_key_id = aws_kms_key.backend_firehose_dest_key.key_id
}

resource "aws_s3_bucket" "backend_cw_logs_bucket" {
  provider      = aws.ami
  count         = var.create_bucket ? 1 : 0
  bucket        = var.backend_cw_logs_bucket_name
  force_destroy = var.force_destroy_bucket

  tags = {
    Name = "${var.backend_prefix}cw-logs-bucket"
  }
}

data "aws_s3_bucket" "backend_existing" {
  provider = aws.ami
  count    = var.create_bucket ? 0 : 1
  bucket   = var.backend_cw_logs_bucket_name
}

# S3 bucket configurations for frontend
resource "aws_s3_bucket_public_access_block" "frontend_cw_logs_public_block" {
  provider = aws.ami
  count    = var.create_bucket ? 1 : 0
  bucket   = aws_s3_bucket.frontend_cw_logs_bucket[0].id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "frontend_cw_logs_sse" {
  provider = aws.ami
  count    = var.create_bucket ? 1 : 0
  bucket   = aws_s3_bucket.frontend_cw_logs_bucket[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.frontend_firehose_dest_key.arn
    }
  }
}

# S3 bucket configurations for backend
resource "aws_s3_bucket_public_access_block" "backend_cw_logs_public_block" {
  provider = aws.ami
  count    = var.create_bucket ? 1 : 0
  bucket   = aws_s3_bucket.backend_cw_logs_bucket[0].id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "backend_cw_logs_sse" {
  provider = aws.ami
  count    = var.create_bucket ? 1 : 0
  bucket   = aws_s3_bucket.backend_cw_logs_bucket[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.backend_firehose_dest_key.arn
    }
  }
}

# Local helpers for frontend bucket
locals {
  frontend_bucket_arn = var.create_bucket ? aws_s3_bucket.frontend_cw_logs_bucket[0].arn : data.aws_s3_bucket.frontend_existing[0].arn
  frontend_bucket_id  = var.create_bucket ? aws_s3_bucket.frontend_cw_logs_bucket[0].id : data.aws_s3_bucket.frontend_existing[0].id
}

# Local helpers for backend bucket
locals {
  backend_bucket_arn = var.create_bucket ? aws_s3_bucket.backend_cw_logs_bucket[0].arn : data.aws_s3_bucket.backend_existing[0].arn
  backend_bucket_id  = var.create_bucket ? aws_s3_bucket.backend_cw_logs_bucket[0].id : data.aws_s3_bucket.backend_existing[0].id
}

######################################################
# FRONTEND IAM ROLES AND POLICIES
######################################################
# IAM role that Frontend Firehose service will assume
resource "aws_iam_role" "frontend_firehose_role" {
  provider = aws.ami
  name     = "frontend_firehose_delivery_role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "firehose.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_policy" "frontend_firehose_s3_policy" {
  provider    = aws.ami
  name        = "frontend_firehose_s3_put_policy"
  description = "Policy that allows Frontend Firehose to put objects into S3 and use the KMS key"

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect = "Allow",
        Action = [
          "s3:PutObject",
          "s3:PutObjectAcl",
          "s3:ListBucket",
          "s3:GetBucketLocation"
        ],
        Resource = [
          local.frontend_bucket_arn,
          "${local.frontend_bucket_arn}/*"
        ]
      },
      {
        Effect = "Allow",
        Action = [
          "kms:Encrypt",
          "kms:Decrypt",
          "kms:GenerateDataKey",
          "kms:DescribeKey"
        ],
        Resource = aws_kms_key.frontend_firehose_dest_key.arn
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "frontend_firehose_attach_policy" {
  provider   = aws.ami
  role       = aws_iam_role.frontend_firehose_role.name
  policy_arn = aws_iam_policy.frontend_firehose_s3_policy.arn
}

# IAM role that CloudWatch Logs will assume for frontend
resource "aws_iam_role" "frontend_logs_to_firehose_role" {
  provider = aws.ami
  name     = "frontend_logs_to_firehose_role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect = "Allow",
        Principal = {
          Service = "logs.${var.frontend_aws_region}.amazonaws.com"
        },
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_policy" "frontend_logs_to_firehose_policy" {
  provider = aws.ami
  name     = "frontend_logs_to_firehose_policy"

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect = "Allow",
        Action = [
          "firehose:PutRecord",
          "firehose:PutRecordBatch"
        ],
        Resource = aws_kinesis_firehose_delivery_stream.frontend_cw_to_s3.arn
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "frontend_attach_logs_to_firehose_policy" {
  provider   = aws.ami
  role       = aws_iam_role.frontend_logs_to_firehose_role.name
  policy_arn = aws_iam_policy.frontend_logs_to_firehose_policy.arn
}

######################################################
# BACKEND IAM ROLES AND POLICIES
######################################################
# IAM role that Backend Firehose service will assume
resource "aws_iam_role" "backend_firehose_role" {
  provider = aws.ami
  name     = "backend_firehose_delivery_role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "firehose.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_policy" "backend_firehose_s3_policy" {
  provider    = aws.ami
  name        = "backend_firehose_s3_put_policy"
  description = "Policy that allows Backend Firehose to put objects into S3 and use the KMS key"

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect = "Allow",
        Action = [
          "s3:PutObject",
          "s3:PutObjectAcl",
          "s3:ListBucket",
          "s3:GetBucketLocation"
        ],
        Resource = [
          local.backend_bucket_arn,
          "${local.backend_bucket_arn}/*"
        ]
      },
      {
        Effect = "Allow",
        Action = [
          "kms:Encrypt",
          "kms:Decrypt",
          "kms:GenerateDataKey",
          "kms:DescribeKey"
        ],
        Resource = aws_kms_key.backend_firehose_dest_key.arn
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "backend_firehose_attach_policy" {
  provider   = aws.ami
  role       = aws_iam_role.backend_firehose_role.name
  policy_arn = aws_iam_policy.backend_firehose_s3_policy.arn
}

# IAM role that CloudWatch Logs will assume for backend
resource "aws_iam_role" "backend_logs_to_firehose_role" {
  provider = aws.ami
  name     = "backend_logs_to_firehose_role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect = "Allow",
        Principal = {
          Service = "logs.${var.backend_aws_region}.amazonaws.com"
        },
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_policy" "backend_logs_to_firehose_policy" {
  provider = aws.ami
  name     = "backend_logs_to_firehose_policy"

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect = "Allow",
        Action = [
          "firehose:PutRecord",
          "firehose:PutRecordBatch"
        ],
        Resource = aws_kinesis_firehose_delivery_stream.backend_cw_to_s3.arn
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "backend_attach_logs_to_firehose_policy" {
  provider   = aws.ami
  role       = aws_iam_role.backend_logs_to_firehose_role.name
  policy_arn = aws_iam_policy.backend_logs_to_firehose_policy.arn
}

######################################################
# FRONTEND FIREHOSE AND DESTINATION
######################################################
# Frontend Kinesis Firehose delivery stream
resource "aws_kinesis_firehose_delivery_stream" "frontend_cw_to_s3" {
  provider    = aws.frontend_dest_in_source_region
  name        = "frontend-cw-logs-to-s3"
  destination = "extended_s3"

  extended_s3_configuration {
    role_arn           = aws_iam_role.frontend_firehose_role.arn
    bucket_arn         = local.frontend_bucket_arn
    buffering_size     = var.firehose_buffer_size_mb
    buffering_interval = var.firehose_buffer_interval_seconds
    compression_format = "GZIP"
    kms_key_arn        = aws_kms_key.frontend_firehose_dest_key.arn
    prefix             = "frontend-logs/"
  }

  depends_on = [aws_iam_role_policy_attachment.frontend_firehose_attach_policy]
}

resource "time_sleep" "wait_for_frontend_firehose" {
  depends_on = [
    aws_kinesis_firehose_delivery_stream.frontend_cw_to_s3,
    aws_iam_role_policy_attachment.frontend_attach_logs_to_firehose_policy
  ]
  create_duration = "15s"
}

# Frontend CloudWatch Logs Destination
resource "aws_cloudwatch_log_destination" "frontend_cw_dest" {
  provider   = aws.frontend_dest_in_source_region
  name       = "frontend-cw-to-firehose-${var.frontend_cw_logs_bucket_name}"
  role_arn   = aws_iam_role.frontend_logs_to_firehose_role.arn
  target_arn = aws_kinesis_firehose_delivery_stream.frontend_cw_to_s3.arn

  depends_on = [
    aws_kinesis_firehose_delivery_stream.frontend_cw_to_s3,
    aws_iam_role_policy_attachment.frontend_attach_logs_to_firehose_policy,
    time_sleep.wait_for_frontend_firehose
  ]
}

resource "time_sleep" "wait_for_frontend_destination" {
  depends_on      = [aws_cloudwatch_log_destination.frontend_cw_dest]
  create_duration = "30s"
}

resource "aws_cloudwatch_log_destination_policy" "frontend_cw_dest_policy" {
  provider         = aws.frontend_dest_in_source_region
  destination_name = aws_cloudwatch_log_destination.frontend_cw_dest.name

  access_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Sid       = "AllowSourceAccountPutSubscriptionFilter"
        Effect    = "Allow"
        Principal = { AWS = var.frontend_account_id }
        Action    = "logs:PutSubscriptionFilter"
        Resource  = aws_cloudwatch_log_destination.frontend_cw_dest.arn
      }
    ]
  })

  depends_on = [
    aws_cloudwatch_log_destination.frontend_cw_dest,
    time_sleep.wait_for_frontend_destination
  ]
}

######################################################
# BACKEND FIREHOSE AND DESTINATION
######################################################
# Backend Kinesis Firehose delivery stream
resource "aws_kinesis_firehose_delivery_stream" "backend_cw_to_s3" {
  provider    = aws.backend_dest_in_source_region
  name        = "backend-cw-logs-to-s3"
  destination = "extended_s3"

  extended_s3_configuration {
    role_arn           = aws_iam_role.backend_firehose_role.arn
    bucket_arn         = local.backend_bucket_arn
    buffering_size     = var.firehose_buffer_size_mb
    buffering_interval = var.firehose_buffer_interval_seconds
    compression_format = "GZIP"
    kms_key_arn        = aws_kms_key.backend_firehose_dest_key.arn
    prefix             = "backend-logs/"
  }

  depends_on = [aws_iam_role_policy_attachment.backend_firehose_attach_policy]
}

resource "time_sleep" "wait_for_backend_firehose" {
  depends_on = [
    aws_kinesis_firehose_delivery_stream.backend_cw_to_s3,
    aws_iam_role_policy_attachment.backend_attach_logs_to_firehose_policy
  ]
  create_duration = "15s"
}

# Backend CloudWatch Logs Destination
resource "aws_cloudwatch_log_destination" "backend_cw_dest" {
  provider   = aws.backend_dest_in_source_region
  name       = "backend-cw-to-firehose-${var.backend_cw_logs_bucket_name}"
  role_arn   = aws_iam_role.backend_logs_to_firehose_role.arn
  target_arn = aws_kinesis_firehose_delivery_stream.backend_cw_to_s3.arn

  depends_on = [
    aws_kinesis_firehose_delivery_stream.backend_cw_to_s3,
    aws_iam_role_policy_attachment.backend_attach_logs_to_firehose_policy,
    time_sleep.wait_for_backend_firehose
  ]
}

resource "time_sleep" "wait_for_backend_destination" {
  depends_on      = [aws_cloudwatch_log_destination.backend_cw_dest]
  create_duration = "30s"
}

resource "aws_cloudwatch_log_destination_policy" "backend_cw_dest_policy" {
  provider         = aws.backend_dest_in_source_region
  destination_name = aws_cloudwatch_log_destination.backend_cw_dest.name

  access_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Sid       = "AllowSourceAccountPutSubscriptionFilter"
        Effect    = "Allow"
        Principal = { AWS = var.backend_account_id }
        Action    = "logs:PutSubscriptionFilter"
        Resource  = aws_cloudwatch_log_destination.backend_cw_dest.arn
      }
    ]
  })

  depends_on = [
    aws_cloudwatch_log_destination.backend_cw_dest,
    time_sleep.wait_for_backend_destination
  ]
}

######################################################
# DIAGNOSTIC RESOURCES
######################################################
resource "null_resource" "diagnose_frontend_destination" {
  triggers = {
    destination_name = aws_cloudwatch_log_destination.frontend_cw_dest.name
    destination_arn  = aws_cloudwatch_log_destination.frontend_cw_dest.arn
  }

  provisioner "local-exec" {
    interpreter = ["/bin/bash", "-c"]
    command     = <<EOT
set -euo pipefail
name="${self.triggers.destination_name}"
arn="${self.triggers.destination_arn}"
region="${var.frontend_aws_region}"
profile="${var.ami_aws_profile}"
outfile="/tmp/frontend_cw_dest_debug_$(date +%s).log"

echo "FRONTEND DESTINATION DEBUG: name=$name arn=$arn region=$region profile=$profile" > "$outfile"
echo "==== sts get-caller-identity ====" >> "$outfile" 2>&1
aws sts get-caller-identity --profile "$profile" >> "$outfile" 2>&1 || echo "sts call failed" >> "$outfile"
echo "==== describe-destinations (region=$region) ====" >> "$outfile" 2>&1
aws logs describe-destinations --region "$region" --profile "$profile" >> "$outfile" 2>&1 || echo "describe-destinations failed" >> "$outfile"
echo "Wrote frontend diagnostic log to $outfile"
exit 0
EOT
  }

  depends_on = [aws_cloudwatch_log_destination.frontend_cw_dest, time_sleep.wait_for_frontend_destination]
}

resource "null_resource" "diagnose_backend_destination" {
  triggers = {
    destination_name = aws_cloudwatch_log_destination.backend_cw_dest.name
    destination_arn  = aws_cloudwatch_log_destination.backend_cw_dest.arn
  }

  provisioner "local-exec" {
    interpreter = ["/bin/bash", "-c"]
    command     = <<EOT
set -euo pipefail
name="${self.triggers.destination_name}"
arn="${self.triggers.destination_arn}"
region="${var.backend_aws_region}"
profile="${var.ami_aws_profile}"
outfile="/tmp/backend_cw_dest_debug_$(date +%s).log"

echo "BACKEND DESTINATION DEBUG: name=$name arn=$arn region=$region profile=$profile" > "$outfile"
echo "==== sts get-caller-identity ====" >> "$outfile" 2>&1
aws sts get-caller-identity --profile "$profile" >> "$outfile" 2>&1 || echo "sts call failed" >> "$outfile"
echo "==== describe-destinations (region=$region) ====" >> "$outfile" 2>&1
aws logs describe-destinations --region "$region" --profile "$profile" >> "$outfile" 2>&1 || echo "describe-destinations failed" >> "$outfile"
echo "Wrote backend diagnostic log to $outfile"
exit 0
EOT
  }

  depends_on = [aws_cloudwatch_log_destination.backend_cw_dest, time_sleep.wait_for_backend_destination]
}