# #############################################################
# # IAM Role for Session Manager
# #############################################################

# # IAM Role for EC2 instances to access Session Manager
resource "aws_iam_role" "backend_session_manager_role" {
  provider = aws.backend
  name     = "${var.backend_prefix}-session-manager-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "${var.backend_prefix}-session-manager-role"
    # environment = var.backend_environment
  }
}

# # Attach AWS managed policy for Session Manager
resource "aws_iam_role_policy_attachment" "backend_session_manager_policy" {
  provider   = aws.backend
  role       = aws_iam_role.backend_session_manager_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# # Instance profile for EC2 instances
resource "aws_iam_instance_profile" "backend_session_manager_profile" {
  provider = aws.backend
  name     = "${var.backend_prefix}-session-manager-profile"
  role     = aws_iam_role.backend_session_manager_role.name

  tags = {
    Name = "${var.backend_prefix}-session-manager-profile"
    # environment = var.backend_environment
  }
}

# #############################################################
# # Security Group for Session Manager
# #############################################################

resource "aws_security_group" "backend_session_manager_sg" {
  provider    = aws.backend
  name        = "${var.backend_prefix}-session-manager-sg"
  description = "Security group for Session Manager access"
  vpc_id      = aws_vpc.backend_vpc.id

  tags = {
    Name = "${var.backend_prefix}-session-manager-sg"
    # environment = var.backend_environment
  }
}

# Egress rule for HTTPS traffic to VPC endpoints (Session Manager)
resource "aws_vpc_security_group_egress_rule" "backend_session_manager_https_egress" {
  provider          = aws.backend
  security_group_id = aws_security_group.backend_session_manager_sg.id
  # The recommended practice is least privilege: restrict outbound traffic to only the necessary destination IPs or endpoint security group for SSM connectivity.
  referenced_security_group_id = aws_security_group.backend_vpc_endpoint_sg.id
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
  description                  = "HTTPS outbound for Session Manager to VPC endpoints"

  tags = {
    Name = "${var.backend_prefix}-session-manager-https-egress"
    # environment = var.backend_environment
  }
}

resource "aws_vpc_security_group_egress_rule" "backend_to_hcp_vault_egress" {
  provider          = aws.backend
  security_group_id = aws_security_group.backend_session_manager_sg.id
  # The recommended practice is least privilege: restrict outbound traffic to only the necessary destination IPs or endpoint security group for SSM connectivity.
  # referenced_security_group_id = aws_security_group.vpc_endpoint_sg.id
  from_port   = 8200
  to_port     = 8200
  ip_protocol = "tcp"
  cidr_ipv4   = var.hvn_cidr_block
  description = "HTTPS outbound for Session Manager to VPC endpoints"

  tags = {
    Name = "${var.backend_prefix}-session-manager-https-egress"
    # environment = var.backend_environment
  }
}

# #############################################################
# # VPC Endpoints for Session Manager
# #############################################################

# # VPC Endpoint for SSM
resource "aws_vpc_endpoint" "backend_ssm" {
  provider          = aws.backend
  vpc_id            = aws_vpc.backend_vpc.id
  service_name      = "com.amazonaws.${var.backend_aws_region}.ssm"
  vpc_endpoint_type = "Interface"
  subnet_ids = [
    aws_subnet.backend_private_subnet01.id,
    aws_subnet.backend_private_subnet02.id,
    aws_subnet.backend_private_subnet03.id
  ]
  security_group_ids  = [aws_security_group.backend_vpc_endpoint_sg.id]
  private_dns_enabled = true

  tags = {
    Name = "${var.backend_prefix}-ssm-endpoint"
    # environment = var.backend_environment
  }
}

# # VPC Endpoint for SSM Messages
resource "aws_vpc_endpoint" "backend_ssm_messages" {
  provider          = aws.backend
  vpc_id            = aws_vpc.backend_vpc.id
  service_name      = "com.amazonaws.${var.backend_aws_region}.ssmmessages"
  vpc_endpoint_type = "Interface"
  subnet_ids = [
    aws_subnet.backend_private_subnet01.id,
    aws_subnet.backend_private_subnet02.id,
    aws_subnet.backend_private_subnet03.id
  ]
  security_group_ids  = [aws_security_group.backend_vpc_endpoint_sg.id]
  private_dns_enabled = true

  tags = {
    Name = "${var.backend_prefix}-ssm-messages-endpoint"
    # environment = var.backend_environment
  }
}

# # VPC Endpoint for EC2 Messages
resource "aws_vpc_endpoint" "backend_ec2_messages" {
  provider          = aws.backend
  vpc_id            = aws_vpc.backend_vpc.id
  service_name      = "com.amazonaws.${var.backend_aws_region}.ec2messages"
  vpc_endpoint_type = "Interface"
  subnet_ids = [
    aws_subnet.backend_private_subnet01.id,
    aws_subnet.backend_private_subnet02.id,
    aws_subnet.backend_private_subnet03.id
  ]
  security_group_ids  = [aws_security_group.backend_vpc_endpoint_sg.id]
  private_dns_enabled = true

  tags = {
    Name        = "${var.backend_prefix}-ec2-messages-endpoint"
    environment = var.backend_environment
  }
}

# # Security group for VPC Endpoints
resource "aws_security_group" "backend_vpc_endpoint_sg" {
  provider    = aws.backend
  name        = "${var.backend_prefix}-vpc-endpoint-sg"
  description = "Security group for VPC endpoints"
  vpc_id      = aws_vpc.backend_vpc.id

  tags = {
    Name = "${var.backend_prefix}-vpc-endpoint-sg"
    # environment = var.backend_environment
  }
}

# # Ingress rule for HTTPS traffic from VPC
resource "aws_vpc_security_group_ingress_rule" "backend_vpc_endpoint_https_ingress" {
  provider          = aws.backend
  security_group_id = aws_security_group.backend_vpc_endpoint_sg.id
  cidr_ipv4         = var.backend_vpc_address_space
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  description       = "HTTPS from VPC for Session Manager"

  tags = {
    Name        = "${var.backend_prefix}-vpc-endpoint-https-ingress"
    environment = var.backend_environment
  }
}

# # Egress rule for all outbound traffic (VPC endpoints need this for AWS service communication)
resource "aws_vpc_security_group_egress_rule" "backend_vpc_endpoint_all_egress" {
  provider          = aws.backend
  security_group_id = aws_security_group.backend_vpc_endpoint_sg.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
  description       = "All outbound traffic for VPC endpoint functionality"

  tags = {
    Name = "${var.backend_prefix}-vpc-endpoint-all-egress"
    # environment = var.backend_environment
  }
}
