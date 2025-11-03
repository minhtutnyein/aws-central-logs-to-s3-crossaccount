#############################################################
# EC2 Instances AMI Accept From AMI Account
#############################################################

resource "aws_ami_launch_permission" "share_to_frontend" {
  provider   = aws.ami
  image_id   = data.aws_ami.vault_ami.id
  account_id = data.aws_caller_identity.frontend.account_id
}

# Share snapshots with frontend account
# Share snapshots with frontend account
resource "aws_snapshot_create_volume_permission" "share_snapshots_frontend" {
  provider = aws.ami

  for_each = toset(compact([
    for bdm in data.aws_ami.vault_ami.block_device_mappings :
    try(bdm.ebs["snapshot_id"], "")
  ]))

  snapshot_id = each.value
  account_id  = data.aws_caller_identity.frontend.account_id
}

# Copy AMI to backend region (if different)
resource "aws_ami_copy" "vault_ami_frontend" {
  provider          = aws.frontend
  name              = "vault-ami-frontend-copy"
  source_ami_id     = data.aws_ami.vault_ami.id
  source_ami_region = var.ami_aws_region # e.g., "us-east-1"

  depends_on = [
    aws_ami_launch_permission.share_to_frontend,
    aws_snapshot_create_volume_permission.share_snapshots_frontend
  ]
}

#############################################################
# Frontend Private Instance 01
#############################################################

resource "aws_instance" "frontend_private_instance01" {
  provider               = aws.frontend
  ami                    = aws_ami_copy.vault_ami_frontend.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.frontend_private_subnet01.id
  iam_instance_profile   = aws_iam_instance_profile.frontend_session_manager_profile.name
  vpc_security_group_ids = [aws_security_group.frontend_session_manager_sg.id]

  tags = {
    Name = "${var.frontend_prefix}-private-instance01"
    # environment = "${var.frontend_environment}"
  }
}
# #############################################################
# # Frontend Private Instance 02
# #############################################################

resource "aws_instance" "frontend_private_instance02" {
  provider               = aws.frontend
  ami                    = aws_ami_copy.vault_ami_frontend.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.frontend_private_subnet02.id
  iam_instance_profile   = aws_iam_instance_profile.frontend_session_manager_profile.name
  vpc_security_group_ids = [aws_security_group.frontend_session_manager_sg.id]

  tags = {
    Name = "${var.frontend_prefix}-private-instance02"
    # environment = "${var.frontend_environment}"
  }
}

# #############################################################
# # Frontend Private Instance 03
# #############################################################

resource "aws_instance" "frontend_private_instance03" {
  provider               = aws.frontend
  ami                    = aws_ami_copy.vault_ami_frontend.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.frontend_private_subnet03.id
  iam_instance_profile   = aws_iam_instance_profile.frontend_session_manager_profile.name
  vpc_security_group_ids = [aws_security_group.frontend_session_manager_sg.id]

  tags = {
    Name = "${var.frontend_prefix}-private-instance03"
    # environment = "${var.frontend_environment}"
  }
}