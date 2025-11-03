data "aws_caller_identity" "frontend" {
  provider = aws.frontend
}

data "aws_caller_identity" "backend" {
  provider = aws.backend
}

data "aws_caller_identity" "ami" {
  provider = aws.ami
}

# data "hcp_packer_version" "frontend_packer_version" {
#   bucket_name  = var.packer_bucket_name
#   channel_name = var.packer_bucket_channel
# }

# data "hcp_packer_artifact" "frontend_ami_image" {
#   bucket_name         = var.packer_bucket_name
#   version_fingerprint = data.hcp_packer_version.frontend_packer_version.fingerprint
#   platform            = "aws"
#   region              = var.ami_aws_region
# }

data "aws_ami" "vault_ami" {
  provider    = aws.ami
  most_recent = true
  owners      = ["self"]

  filter {
    name   = "name"
    values = ["mhn-kor-ubuntu-vault-cli-*"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

# resource "aws_ami_launch_permission" "accetp_to_frontend" {
#   provider = aws.ami
#   image_id = data.aws_ami-vault_ami.id
#   account_id = data.aws_caller_identity.frontend.account_id
# }

# resource "aws_ami_launch_permission" "accetp_to_backend" {
#   provider = aws.ami
#   image_id = data.aws_ami-vault_ami.id
#   account_id = data.aws_caller_identity.backend.account_id
# }