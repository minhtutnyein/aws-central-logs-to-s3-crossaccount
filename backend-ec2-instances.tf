#############################################################
# EC2 Instances AMI Accept From AMI Account
#############################################################

resource "aws_ami_launch_permission" "share_to_backend" {
  provider   = aws.ami
  image_id   = data.aws_ami.vault_ami.id
  account_id = data.aws_caller_identity.backend.account_id
}

# Share snapshots with backend account
# Share snapshots with backend account
resource "aws_snapshot_create_volume_permission" "share_snapshots_backend" {
  provider = aws.ami

  for_each = toset(compact([
    for bdm in data.aws_ami.vault_ami.block_device_mappings :
    try(bdm.ebs["snapshot_id"], "")
  ]))

  snapshot_id = each.value
  account_id  = data.aws_caller_identity.backend.account_id
}

# Copy AMI to backend region (if different)
resource "aws_ami_copy" "vault_ami_backend" {
  provider          = aws.backend
  name              = "vault-ami-backend-copy"
  source_ami_id     = data.aws_ami.vault_ami.id
  source_ami_region = var.ami_aws_region # e.g., "us-east-1"

  depends_on = [
    aws_ami_launch_permission.share_to_backend,
    aws_snapshot_create_volume_permission.share_snapshots_backend
  ]
}

#############################################################
# backend Private Instance 01
#############################################################

resource "aws_instance" "backend_private_instance01" {
  provider               = aws.backend
  ami                    = aws_ami_copy.vault_ami_backend.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.backend_private_subnet01.id
  iam_instance_profile   = aws_iam_instance_profile.backend_session_manager_profile.name
  vpc_security_group_ids = [aws_security_group.backend_session_manager_sg.id]

  tags = {
    Name = "${var.backend_prefix}-private-instance01"
    # environment = "${var.backend_environment}"
  }
}
# #############################################################
# # backend Private Instance 02
# #############################################################

resource "aws_instance" "backend_private_instance02" {
  provider               = aws.backend
  ami                    = aws_ami_copy.vault_ami_backend.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.backend_private_subnet02.id
  iam_instance_profile   = aws_iam_instance_profile.backend_session_manager_profile.name
  vpc_security_group_ids = [aws_security_group.backend_session_manager_sg.id]

  tags = {
    Name = "${var.backend_prefix}-private-instance02"
    # environment = "${var.backend_environment}"
  }
}

# #############################################################
# # backend Private Instance 03
# #############################################################

resource "aws_instance" "backend_private_instance03" {
  provider               = aws.backend
  ami                    = aws_ami_copy.vault_ami_backend.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.backend_private_subnet03.id
  iam_instance_profile   = aws_iam_instance_profile.backend_session_manager_profile.name
  vpc_security_group_ids = [aws_security_group.backend_session_manager_sg.id]

  tags = {
    Name = "${var.backend_prefix}-private-instance03"
    # environment = "${var.backend_environment}"
  }
}