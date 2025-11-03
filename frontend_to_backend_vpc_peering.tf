#############################################################
# VPC Peering Connection (initiated from backend)
#############################################################

resource "aws_vpc_peering_connection" "backend_to_frontend" {
  provider = aws.backend

  vpc_id        = aws_vpc.backend_vpc.id
  peer_vpc_id   = aws_vpc.frontend_vpc.id # ✅ Using data source
  peer_owner_id = data.aws_caller_identity.frontend.account_id
  peer_region   = var.frontend_aws_region

  tags = {
    Name        = "${var.backend_prefix}-to-${var.frontend_prefix}-peering"
    Environment = var.backend_environment
    Side        = "Requester"
  }
}

# #############################################################
# # Accept VPC Peering Connection (from frontend side)
# #############################################################

resource "aws_vpc_peering_connection_accepter" "frontend_accept" {
  provider = aws.frontend

  vpc_peering_connection_id = aws_vpc_peering_connection.backend_to_frontend.id
  auto_accept               = true

  tags = {
    Name = "${var.frontend_prefix}-accept-${var.backend_prefix}-peering"
    # Environment = var.frontend_environment
    Side = "Accepter"
  }
}

# #############################################################
# # Enable DNS resolution for peering connection
# #############################################################

resource "aws_vpc_peering_connection_options" "backend_options" {
  provider = aws.backend

  vpc_peering_connection_id = aws_vpc_peering_connection.backend_to_frontend.id

  requester {
    allow_remote_vpc_dns_resolution = true
  }

  depends_on = [aws_vpc_peering_connection_accepter.frontend_accept]
}

resource "aws_vpc_peering_connection_options" "frontend_options" {
  provider = aws.frontend

  vpc_peering_connection_id = aws_vpc_peering_connection.backend_to_frontend.id

  accepter {
    allow_remote_vpc_dns_resolution = true
  }

  depends_on = [aws_vpc_peering_connection_accepter.frontend_accept]
}

#############################################################
# Backend → Frontend Routes
#############################################################
resource "aws_route" "backend_to_frontend" {
  provider = aws.backend
  # Use a map with static keys so Terraform can determine the instances
  # (values may be unknown until apply, which is fine when keys are static).
  for_each = {
    backend_private_rtb01 = aws_route_table.backend_private_rtb01.id
    backend_private_rtb02 = aws_route_table.backend_private_rtb02.id
    backend_private_rtb03 = aws_route_table.backend_private_rtb03.id
  }

  route_table_id            = each.value
  destination_cidr_block    = var.frontend_vpc_address_space
  vpc_peering_connection_id = aws_vpc_peering_connection.backend_to_frontend.id

  depends_on = [aws_vpc_peering_connection_accepter.frontend_accept]

  lifecycle {
    create_before_destroy = true
  }
}

#############################################################
# Frontend → Backend Routes
#############################################################
resource "aws_route" "frontend_to_backend" {
  provider = aws.frontend
  # Use static keys for the for_each map so plan can determine resource keys.
  for_each = {
    frontend_private_rtb01 = aws_route_table.frontend_private_rtb01.id
    frontend_private_rtb02 = aws_route_table.frontend_private_rtb02.id
    frontend_private_rtb03 = aws_route_table.frontend_private_rtb03.id
  }

  route_table_id            = each.value
  destination_cidr_block    = var.backend_vpc_address_space
  vpc_peering_connection_id = aws_vpc_peering_connection.backend_to_frontend.id

  depends_on = [aws_vpc_peering_connection_accepter.frontend_accept]

  lifecycle {
    create_before_destroy = true
  }
}

