#########################################################
# Create VPC Peering between AWS Frontend VPC and HCP HVN
#########################################################

resource "hcp_aws_network_peering" "hcp_to_frontend_aws" {
  provider = hcp # ✅ FIXED: Changed from aws.frontend to hcp

  hvn_id     = hcp_hvn.aws_hcp_vault_hvn.hvn_id
  peering_id = "${var.frontend_prefix}-hcp-to-aws"

  # Correct argument names
  peer_account_id = data.aws_caller_identity.frontend.account_id
  peer_vpc_id     = aws_vpc.frontend_vpc.id
  peer_vpc_region = var.frontend_aws_region

  depends_on = [hcp_hvn.aws_hcp_vault_hvn]
}

# Step 2: Accept the Peering Request on Frontend AWS side
resource "aws_vpc_peering_connection_accepter" "accept_hcp_peering_frontend" {
  provider = aws.frontend # ✅ CORRECT: This is an AWS resource

  vpc_peering_connection_id = hcp_aws_network_peering.hcp_to_frontend_aws.provider_peering_id
  auto_accept               = true

  tags = {
    Name = "${var.frontend_prefix}-hcp-peering"
  }
}

# Step 3: Add route from Frontend AWS VPC to HCP HVN
resource "aws_route" "frontend_aws_to_hcp_route" {
  provider = aws.frontend # ✅ CORRECT: This is an AWS resource

  route_table_id            = aws_route_table.frontend_private_rtb01.id
  destination_cidr_block    = var.hvn_cidr_block
  vpc_peering_connection_id = aws_vpc_peering_connection_accepter.accept_hcp_peering_frontend.id
}

# Step 4: Add route from HCP HVN to Frontend AWS VPC
resource "hcp_hvn_route" "hcp_to_frontend_aws_route" {
  provider = hcp # ✅ FIXED: Changed from aws.frontend to hcp

  hvn_link         = hcp_hvn.aws_hcp_vault_hvn.self_link
  hvn_route_id     = "${var.frontend_prefix}-to-aws"
  destination_cidr = var.frontend_vpc_address_space
  target_link      = hcp_aws_network_peering.hcp_to_frontend_aws.self_link
}

#########################################################
# Create VPC Peering between AWS Backend VPC and HCP HVN
#########################################################

resource "hcp_aws_network_peering" "hcp_to_backend_aws" {
  provider = hcp # ✅ FIXED: Changed from aws.backend to hcp

  hvn_id     = hcp_hvn.aws_hcp_vault_hvn.hvn_id
  peering_id = "${var.backend_prefix}-hcp-to-aws"

  # Correct argument names
  peer_account_id = data.aws_caller_identity.backend.account_id
  peer_vpc_id     = aws_vpc.backend_vpc.id
  peer_vpc_region = var.backend_aws_region

  depends_on = [hcp_hvn.aws_hcp_vault_hvn]
}

# Step 2: Accept the Peering Request on Backend AWS side
resource "aws_vpc_peering_connection_accepter" "accept_hcp_peering_backend" {
  provider = aws.backend # ✅ CORRECT: This is an AWS resource

  vpc_peering_connection_id = hcp_aws_network_peering.hcp_to_backend_aws.provider_peering_id
  auto_accept               = true

  tags = {
    Name = "${var.backend_prefix}-hcp-peering"
  }
}

# Step 3: Add route from Backend AWS VPC to HCP HVN
resource "aws_route" "backend_aws_to_hcp_route" {
  provider = aws.backend # ✅ CORRECT: This is an AWS resource

  route_table_id            = aws_route_table.backend_private_rtb01.id
  destination_cidr_block    = var.hvn_cidr_block
  vpc_peering_connection_id = aws_vpc_peering_connection_accepter.accept_hcp_peering_backend.id
}

# Step 4: Add route from HCP HVN to Backend AWS VPC
resource "hcp_hvn_route" "hcp_to_backend_aws_route" {
  provider = hcp # ✅ FIXED: Added hcp provider

  hvn_link         = hcp_hvn.aws_hcp_vault_hvn.self_link
  hvn_route_id     = "${var.backend_prefix}-to-aws"
  destination_cidr = var.backend_vpc_address_space
  target_link      = hcp_aws_network_peering.hcp_to_backend_aws.self_link
}