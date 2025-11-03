/*
  Source-account resources:
  - CloudWatch Log Group for SSM session logs (created in ssm_instance_policy.tf)
  - CloudWatch Logs subscription filter that sends logs to the Kinesis Firehose delivery stream

  This resource references the Firehose delivery stream and the logs->firehose role created in the destination account.
  Both accounts/providers must be part of the same Terraform run (multiple provider aliases configured).
*/

# provider "aws" {
#   alias  = "source"
#   region = var.source_region
# }

/*
  Source-account resources:
  - CloudWatch Log Group for SSM session logs (created in ssm_instance_policy.tf)
  - CloudWatch Logs subscription filter that sends logs to the Kinesis Firehose delivery stream

  This resource references the Firehose delivery stream and the logs->firehose role created in the destination account.
  Both accounts/providers must be part of the same Terraform run (multiple provider aliases configured).
*/

######################################################
# FRONTEND SUBSCRIPTION FILTER
######################################################
resource "aws_cloudwatch_log_subscription_filter" "frontend_ssm_to_firehose" {
  provider        = aws.frontend # source account provider
  name            = "frontend-ssm-to-firehose"
  log_group_name  = aws_cloudwatch_log_group.frontend_ssm_sessions.name
  filter_pattern  = ""
  destination_arn = aws_cloudwatch_log_destination.frontend_cw_dest.arn

  depends_on = [
    aws_cloudwatch_log_destination.frontend_cw_dest,
    aws_cloudwatch_log_destination_policy.frontend_cw_dest_policy
  ]
}

######################################################
# BACKEND SUBSCRIPTION FILTER
######################################################
resource "aws_cloudwatch_log_subscription_filter" "backend_ssm_to_firehose" {
  provider        = aws.backend # source account provider
  name            = "backend-ssm-to-firehose"
  log_group_name  = aws_cloudwatch_log_group.backend_ssm_sessions.name
  filter_pattern  = ""
  destination_arn = aws_cloudwatch_log_destination.backend_cw_dest.arn

  depends_on = [
    aws_cloudwatch_log_destination.backend_cw_dest,
    aws_cloudwatch_log_destination_policy.backend_cw_dest_policy
  ]
}
