/*
  Source account: CloudWatch Log Group and IAM policy for instances (SSM Agent) to push session logs to CloudWatch Logs.
  - Creates the CloudWatch Log Group (if not present)
  - Creates an IAM policy allowing logs:CreateLogGroup/CreateLogStream/PutLogEvents
  - Optionally attaches the policy to an existing instance role named by var.instance_role_name
*/

######################################################
# FRONTEND SSM SESSION LOGGING
######################################################
resource "aws_cloudwatch_log_group" "frontend_ssm_sessions" {
  provider          = aws.frontend
  name              = var.frontend_log_group_name
  retention_in_days = 30
  tags = {
    Name = "${var.frontend_prefix}-ssm-session-logs"
  }
}

data "aws_iam_policy_document" "frontend_ssm_cloudwatch_policy_doc" {
  statement {
    sid    = "SSMCloudWatchLogs"
    effect = "Allow"
    actions = [
      "cloudwatch:PutMetricData",
      "ec2:DescribeVolumes",
      "ec2:DescribeTags",
      "ec2:DescribeInstances",
      "logs:CreateLogGroup",
      "logs:CreateLogStream",
      "logs:PutLogEvents",
      "logs:DescribeLogStreams"
    ]
    resources = [
      aws_cloudwatch_log_group.frontend_ssm_sessions.arn,
      "${aws_cloudwatch_log_group.frontend_ssm_sessions.arn}:*"
    ]
  }
}

resource "aws_iam_policy" "frontend_ssm_to_cw_policy" {
  provider    = aws.frontend
  name        = "frontend-ssm-cloudwatch-session-logs"
  description = "Allow SSM agent on frontend instances to send session data to CloudWatch Logs"
  policy      = data.aws_iam_policy_document.frontend_ssm_cloudwatch_policy_doc.json
}

resource "aws_iam_role_policy_attachment" "frontend_attach_ssm_cw_policy" {
  provider   = aws.frontend
  role       = aws_iam_role.frontend_session_manager_role.name
  policy_arn = aws_iam_policy.frontend_ssm_to_cw_policy.arn
}

######################################################
# BACKEND SSM SESSION LOGGING
######################################################
resource "aws_cloudwatch_log_group" "backend_ssm_sessions" {
  provider          = aws.backend
  name              = var.backend_log_group_name
  retention_in_days = 30
  tags = {
    Name = "${var.backend_prefix}-ssm-session-logs"
  }
}

data "aws_iam_policy_document" "backend_ssm_cloudwatch_policy_doc" {
  statement {
    sid    = "SSMCloudWatchLogs"
    effect = "Allow"
    actions = [
      "cloudwatch:PutMetricData",
      "ec2:DescribeVolumes",
      "ec2:DescribeTags",
      "ec2:DescribeInstances",
      "logs:CreateLogGroup",
      "logs:CreateLogStream",
      "logs:PutLogEvents",
      "logs:DescribeLogStreams"
    ]
    resources = [
      aws_cloudwatch_log_group.backend_ssm_sessions.arn,
      "${aws_cloudwatch_log_group.backend_ssm_sessions.arn}:*"
    ]
  }
}

resource "aws_iam_policy" "backend_ssm_to_cw_policy" {
  provider    = aws.backend
  name        = "backend-ssm-cloudwatch-session-logs"
  description = "Allow SSM agent on backend instances to send session data to CloudWatch Logs"
  policy      = data.aws_iam_policy_document.backend_ssm_cloudwatch_policy_doc.json
}

resource "aws_iam_role_policy_attachment" "backend_attach_ssm_cw_policy" {
  provider   = aws.backend
  role       = aws_iam_role.backend_session_manager_role.name
  policy_arn = aws_iam_policy.backend_ssm_to_cw_policy.arn
}