######################################################
# HCP Provider Variables
######################################################

hcp_project_id    = "448b0f92-78bf-4a00-942c-c9d96bbd5a5c"
hcp_client_id     = "hsENxA8bWFPKyYtL3gC9BsaLJq3mSugf"
hcp_client_secret = "CQIDEM_qlPDsPbk1GPR466UpSuhNb2vTSK0SOmN5hBZ9wzVJ-JzcE5yGLMuTvUc6"


######################################################
# HCP Packer Variables
######################################################

packer_bucket_name    = "vault-ubuntu-ami"
packer_bucket_channel = "latest"

######################################################
# Frontend AWS Variables
######################################################

frontend_aws_region  = "ap-southeast-1"
frontend_aws_profile = "dev-programmatic-admin"
# frontend_account_id  = data.aws_caller_identity.frontend.account_id



######################################################
# Backend AWS Variables
######################################################

backend_aws_region  = "ap-northeast-1"
backend_aws_profile = "staging-programmatic-admin"

######################################################
# AMI AWS Variables
######################################################

ami_aws_region  = "ap-northeast-2"
ami_aws_profile = "master-programmatic-admin"
vault_ami_id    = "ami-08ba2f775dfeda23f"

######################################################
# CloudWatch Logs Bucket Name
######################################################

frontend_log_group_name      = "/frontend/ssm/SessionManagerLogs"
frontend_cw_logs_bucket_name = "central-frontend-logs-bucket"
frontend_account_id          = "495599773202"
backend_log_group_name       = "/backend/ssm/SessionManagerLogs"
backend_cw_logs_bucket_name  = "central-backend-logs-bucket"
backend_account_id           = "993399330108"