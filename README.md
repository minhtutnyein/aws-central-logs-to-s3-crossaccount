 ###  HCP Vault + AWS Cross-Account CloudWatch Logs to S3

This Terraform project creates a complete HashiCorp Cloud Platform (HCP) Vault cluster with AWS integration and sets up cross-account CloudWatch Logs streaming to S3 using Kinesis Data Firehose. It supports both frontend and backend environments with separate log processing pipelines.

The project creates:

1. **HCP Vault Cluster** with AWS network peering
2. **Frontend Environment** (ap-southeast-1) - EC2 instances with SSM Session Manager
3. **Backend Environment** (ap-northeast-1) - EC2 instances with SSM Session Manager  
4. **Cross-Account Log Streaming** - CloudWatch Logs → Kinesis Data Firehose → S3
5. **VPC Peering** between frontend and backend environments

### High Level Architecture Diagram
![alt text](hvp-vault-aws-logs-to-s3-crossaccount.png)

## Data Flow
```bash 
lowchart TB
    subgraph HCP["HashiCorp Cloud Platform"]
        Vault[HCP Vault Cluster<br/>ap-southeast-1]
        HVN[HCP Virtual Network<br/>172.25.16.0/20]
    end

    subgraph SourceAccounts["Source Accounts"]
        subgraph Frontend["Frontend Account (111111111111)<br/>ap-southeast-1"]
            FE_EC2[EC2 Instances<br/>i-014635ac7a9302819<br/>i-0cb71b1b7deffc2a2<br/>i-06cfaa8ae7d52c693]
            FE_SSM[Session Manager]
            FE_LogGroup[CloudWatch Log Group<br/>/frontend/ssm/SessionManagerLogs]
            FE_VPC[Frontend VPC]
        end

        subgraph Backend["Backend Account (222222222222)<br/>ap-northeast-1"]
            BE_EC2[EC2 Instances<br/>i-00bea9be0483f2f64<br/>i-0c9b7f40700edfd77<br/>i-03988922cff97f3c5]
            BE_SSM[Session Manager]
            BE_LogGroup[CloudWatch Log Group<br/>/backend/ssm/SessionManagerLogs]
            BE_VPC[Backend VPC]
        end
    end

    subgraph DestAccount["Destination Account (333333333333)"]
        subgraph FE_Dest["Frontend Log Pipeline<br/>ap-southeast-1"]
            FE_CW_Dest[CloudWatch Logs Destination<br/>frontend-cw-to-firehose-...]
            FE_Firehose[Kinesis Data Firehose<br/>frontend-cw-logs-to-s3]
            FE_S3[S3 Bucket<br/>central-frontend-logs-bucket]
            FE_KMS[KMS Key<br/>frontend encryption]
        end

        subgraph BE_Dest["Backend Log Pipeline<br/>ap-northeast-1"]
            BE_CW_Dest[CloudWatch Logs Destination<br/>backend-cw-to-firehose-...]
            BE_Firehose[Kinesis Data Firehose<br/>backend-cw-logs-to-s3]
            BE_S3[S3 Bucket<br/>central-backend-logs-bucket]
            BE_KMS[KMS Key<br/>backend encryption]
        end
    end
        %% Connections
    Vault -.->|VPC Peering| FE_VPC
    Vault -.->|VPC Peering| BE_VPC
    FE_VPC <-.->|VPC Peering| BE_VPC

    FE_EC2 --> FE_SSM --> FE_LogGroup
    FE_LogGroup -->|Subscription Filter| FE_CW_Dest
    FE_CW_Dest --> FE_Firehose
    FE_Firehose -->|Encrypted| FE_S3
    FE_Firehose --> FE_KMS

    BE_EC2 --> BE_SSM --> BE_LogGroup
    BE_LogGroup -->|Subscription Filter| BE_CW_Dest
    BE_CW_Dest --> BE_Firehose
    BE_Firehose -->|Encrypted| BE_S3
    BE_Firehose --> BE_KMS
```
## Project Structure
```bash
├── backend-aws-vpc.tf
├── backend-ec2-instances.tf
├── backend-session-manager.tf
├── cloudwatch_subscription.tf
├── cross_account_logging_vars.tf
├── data.tf
├── firehose_destination.tf
├── frontend-aws-vpc.tf
├── frontend-ec2-instances.tf
├── frontend-session-manager.tf
├── frontend_to_backend_vpc_peering.tf
├── hcp_hvn.tf
├── hcp_peering.tf
├── outputs.tf
├── provider.tf
├── README.md
├── ssm_instance_policy.tf
├── terraform.tfvars
├── variables.tf
└── version.tf
```

## Prerequisites

1. **Terraform** (>= 1.0+)
2. **AWS CLI** installed and configured
3. **HCP Account** with appropriate permissions
4. **AWS CLI Profiles** configured for all accounts:
   - Frontend account profile
   - Backend account profile  
   - Destination account profile

## Quick Start

### 1. Configure terraform.tfvars

Create a `terraform.tfvars` file with your specific values:

```bash
# HCP Configuration
hcp_project_id    = "your-hcp-project-id"
hcp_client_id     = "your-hcp-client-id"
hcp_client_secret = "your-hcp-client-secret"

# AWS Account and Profile Configuration
frontend_aws_profile = "frontend-profile"
backend_aws_profile  = "backend-profile"
ami_aws_profile      = "destination-profile"

# Region Configuration
frontend_aws_region = "ap-southeast-1"
backend_aws_region  = "ap-northeast-1"
ami_aws_region      = "ap-northeast-2"

# Source Account IDs (for cross-account permissions)
frontend_account_id = "111111111111"
backend_account_id  = "222222222222"
source_account_id   = "333333333333"  # Used for destination policies

# S3 Bucket Configuration
frontend_cw_logs_bucket_name = "central-frontend-logs-bucket"
backend_cw_logs_bucket_name  = "central-backend-logs-bucket"
create_bucket = true
force_destroy_bucket = false #can set to true

# CloudWatch Log Groups
frontend_log_group_name = "/frontend/ssm/SessionManagerLogs"
backend_log_group_name  = "/backend/ssm/SessionManagerLogs"

# Resource Naming
frontend_prefix = "frontend-"
backend_prefix  = "backend-"

# Firehose Configuration
firehose_buffer_size_mb = 5
firehose_buffer_interval_seconds = 300
```

### 2. Initialize and Apply

```bash
cd hcp-aws-log-to-s3-crossaccount
terraform init
terraform validate
terraform plan
terraform apply --auto-approve
```

### 3. Verify Deployment

After successful deployment, you'll see outputs like:

```bash
Apply complete! Resources: 118 added, 0 changed, 0 destroyed.

Outputs:
backend_cloudwatch_destination_arn = "arn:aws:logs:ap-northeast-1:333333333333:destination:backend-cw-to-firehose-central-backend-logs-bucket"
backend_cloudwatch_destination_name = "backend-cw-to-firehose-central-backend-logs-bucket"
backend_firehose_delivery_stream_arn = "arn:aws:firehose:ap-northeast-1:333333333333:deliverystream/backend-cw-logs-to-s3"
backend_instance_ids = {
  "instance01" = "i-004ccd5a7973e0d67"
  "instance02" = "i-0da1bf0fdcfdc17f2"
  "instance03" = "i-0ec843d5fa8f48e41"
}
backend_kms_key_arn = "arn:aws:kms:ap-northeast-2:333333333333:key/937e5e20-0495-4a6a-926a-7de01a589d34"
backend_logs_to_firehose_role_arn = "arn:aws:iam::333333333333:role/backend_logs_to_firehose_role"
backend_peering_connection_id = "pcx-03ae536a6848e9f4f"
backend_peering_connection_status = "PENDING_ACCEPTANCE"
backend_s3_bucket_name = "central-backend-logs-bucket"
backend_session_manager_commands = {
  "instance01" = "aws ssm start-session --target i-004ccd5a7973e0d67"
  "instance02" = "aws ssm start-session --target i-0da1bf0fdcfdc17f2"
  "instance03" = "aws ssm start-session --target i-0ec843d5fa8f48e41"
}
backend_session_manager_role_arn = "arn:aws:iam::222222222222:role/backend-session-manager-role"
backend_vpc_endpoints = {
  "ec2_messages" = "vpce-0d0f98ceefa756c12"
  "ssm" = "vpce-07d80e83845cb3bb0"
  "ssm_messages" = "vpce-0d5fd8f29f5acfd5f"
}
cloudwatch_logs_setup_summary = {
  "backend" = {
    "destination_arn" = "arn:aws:logs:ap-northeast-1:333333333333:destination:backend-cw-to-firehose-central-backend-logs-bucket"
    "firehose_arn" = "arn:aws:firehose:ap-northeast-1:333333333333:deliverystream/backend-cw-logs-to-s3"
    "log_group_name" = "/backend/ssm/SessionManagerLogs"
    "s3_bucket" = "central-backend-logs-bucket"
    "subscription_filter" = "backend-ssm-to-firehose"
  }
  "frontend" = {
    "destination_arn" = "arn:aws:logs:ap-southeast-1:333333333333:destination:frontend-cw-to-firehose-central-frontend-logs-bucket"
    "firehose_arn" = "arn:aws:firehose:ap-southeast-1:333333333333:deliverystream/frontend-cw-logs-to-s3"
    "log_group_name" = "/frontend/ssm/SessionManagerLogs"
    "s3_bucket" = "central-frontend-logs-bucket"
    "subscription_filter" = "frontend-ssm-to-firehose"
  }
}
frontend_cloudwatch_destination_arn = "arn:aws:logs:ap-southeast-1:333333333333:destination:frontend-cw-to-firehose-central-frontend-logs-bucket"
frontend_cloudwatch_destination_name = "frontend-cw-to-firehose-central-frontend-logs-bucket"
frontend_firehose_delivery_stream_arn = "arn:aws:firehose:ap-southeast-1:333333333333:deliverystream/frontend-cw-logs-to-s3"
frontend_instance_ids = {
  "instance01" = "i-01da22bb014cf9faa"
  "instance02" = "i-0bb769984f508b659"
  "instance03" = "i-04ffa1db8c7bd2602"
}
frontend_kms_key_arn = "arn:aws:kms:ap-northeast-2:333333333333:key/e4dafd70-05f5-48e5-9916-b9a75f4a42b0"
frontend_logs_to_firehose_role_arn = "arn:aws:iam::333333333333:role/frontend_logs_to_firehose_role"
frontend_peering_connection_id = "pcx-024a4d19e16812550"
frontend_peering_connection_status = "PENDING_ACCEPTANCE"
frontend_s3_bucket_name = "central-frontend-logs-bucket"
frontend_session_manager_commands = {
  "instance01" = "aws ssm start-session --target i-01da22bb014cf9faa"
  "instance02" = "aws ssm start-session --target i-0bb769984f508b659"
  "instance03" = "aws ssm start-session --target i-04ffa1db8c7bd2602"
}
frontend_session_manager_role_arn = "arn:aws:iam::111111111111:role/frontend-session-manager-role"
frontend_vpc_endpoints = {
  "ec2_messages" = "vpce-085f4aa73364b3023"
  "ssm" = "vpce-0565adc12bc9b0a8a"
  "ssm_messages" = "vpce-064ccf973943454e0"
}
network_info = {
  "cloud_provider" = "aws"
  "hvn_cidr" = "172.25.16.0/20"
  "hvn_id" = "main-hvn"
  "provider_account_id" = "257394489079"
  "region" = "ap-southeast-1"
}
vault_cli_commands = {
  "export_vault_namespace" = "export VAULT_NAMESPACE=admin"
  "vault_auth_help" = "vault auth -method=userpass username=<your-username>"
  "vault_status" = "vault status"
}
vault_connection_info = {
  "cluster_id" = "aws-hcp-vault-cluster"
  "region" = "ap-southeast-1"
  "vault_addr" = tostring(null)
  "vault_namespace" = "admin"
}
vault_namespace = "admin"
vault_private_endpoint_url = "https://aws-hcp-vault-cluster-private-vault-12a66206.958aedb4.z1.hashicorp.cloud:8200"
vault_tier = "dev"
vault_version = "v1.20.3"
vpc_peering_connection_id = "pcx-0d565c86d16e03176"
vpc_peering_status = "pending-acceptance"
```

## Testing the Setup

### 1. Test SSM Session Manager Access

Use the commands from the terraform outputs:

```bash
# Connect to frontend instance
aws ssm start-session --target i-014635ac7a9302819 --profile frontend-profile --region ap-southeast-1

# Connect to backend instance  
aws ssm start-session --target i-00bea9be0483f2f64 --profile backend-profile --region ap-northeast-1
```

### 2. Verify Log Streaming

1. **Start SSM sessions** to generate logs
2. **Check CloudWatch Log Groups** for log entries:
```bash
   # Frontend logs
   aws logs describe-log-streams --log-group-name "/frontend/ssm/SessionManagerLogs" --profile frontend-profile --region ap-southeast-1
   
   # Backend logs
   aws logs describe-log-streams --log-group-name "/backend/ssm/SessionManagerLogs" --profile backend-profile --region ap-northeast-1
   ```

3. **Check S3 buckets** for delivered logs (may take 5-15 minutes):
```bash
   # Frontend logs in S3
   aws s3 ls s3://central-frontend-logs-bucket/frontend-logs/ --profile destination-profile
   
   # Backend logs in S3
   aws s3 ls s3://central-backend-logs-bucket/backend-logs/ --profile destination-profile
   ```

### 3. Verify Firehose Delivery Streams

```bash
# Check frontend Firehose (Singapore)
aws firehose describe-delivery-stream \
  --delivery-stream-name "frontend-cw-logs-to-s3" \
  --region "ap-southeast-1" \
  --profile "destination-profile"

# Check backend Firehose (Tokyo)
aws firehose describe-delivery-stream \
  --delivery-stream-name "backend-cw-logs-to-s3" \
  --region "ap-northeast-1" \
  --profile "destination-profile"
```
### Frontend Verify Results
```bash
aws logs describe-log-streams --log-group-name "/frontend/ssm/SessionManagerLogs" --profile "frontend-profile" --region "ap-southeast-1"
{
    "logStreams": []
}

aws s3 ls s3://central-frontend-logs-bucket/frontend-logs/ --profile "destination-porfile"
                           PRE 2025/
                           
aws firehose describe-delivery-stream   --delivery-stream-name "frontend-cw-logs-to-s3"   --region "ap-southeast-1"   --profile "destination-profile"
{
    "DeliveryStreamDescription": {
        "DeliveryStreamName": "frontend-cw-logs-to-s3",
        "DeliveryStreamARN": "arn:aws:firehose:ap-southeast-1:333333333333:deliverystream/frontend-cw-logs-to-s3",
        "DeliveryStreamStatus": "ACTIVE",
        "DeliveryStreamEncryptionConfiguration": {
            "Status": "DISABLED"
        },
        "DeliveryStreamType": "DirectPut",
        "VersionId": "1",
        "CreateTimestamp": "2025-10-31T14:10:21.674000+08:00",
        "Destinations": [
            {
                "DestinationId": "destinationId-000000000001",
                "S3DestinationDescription": {
                    "RoleARN": "arn:aws:iam::333333333333:role/frontend_firehose_delivery_role",
                    "BucketARN": "arn:aws:s3:::central-frontend-logs-bucket",
                    "Prefix": "frontend-logs/",
                    "BufferingHints": {
                        "SizeInMBs": 5,
                        "IntervalInSeconds": 300
                    },
                    "CompressionFormat": "GZIP",
                    "EncryptionConfiguration": {
                        "KMSEncryptionConfig": {
                            "AWSKMSKeyARN": "arn:aws:kms:ap-northeast-2:333333333333:key/e4dafd70-05f5-48e5-9916-b9a75f4a42b0"
                        }
                    },
                    "CloudWatchLoggingOptions": {
                        "Enabled": false
                    }
                },
                "ExtendedS3DestinationDescription": {
                    "RoleARN": "arn:aws:iam::333333333333:role/frontend_firehose_delivery_role",
                    "BucketARN": "arn:aws:s3:::central-frontend-logs-bucket",
                    "Prefix": "frontend-logs/",
                    "BufferingHints": {
                        "SizeInMBs": 5,
                        "IntervalInSeconds": 300
                    },
                    "CompressionFormat": "GZIP",
                    "EncryptionConfiguration": {
                        "KMSEncryptionConfig": {
                            "AWSKMSKeyARN": "arn:aws:kms:ap-northeast-2:333333333333:key/e4dafd70-05f5-48e5-9916-b9a75f4a42b0"
                        }
                    },
                    "CloudWatchLoggingOptions": {
                        "Enabled": false
                    },
                    "ProcessingConfiguration": {
                        "Enabled": false,
                        "Processors": []
                    },
                    "S3BackupMode": "Disabled",
                    "DataFormatConversionConfiguration": {
                        "Enabled": false
                    },
                    "FileExtension": "",
                    "CustomTimeZone": "UTC"
                }
            }
        ],
        "HasMoreDestinations": false
    }
}
```
### Backend Verify Results
```bash
aws logs describe-log-streams --log-group-name "/backend/ssm/SessionManagerLogs" --profile "backend-profile"
{
    "logStreams": []
}
aws s3 ls s3://central-backend-logs-bucket/backend-logs/ --profile "destination-profile"
                           PRE 2025/
aws firehose describe-delivery-stream --delivery-stream-name "backend-cw-logs-to-s3" --region "ap-northeast-1" --profile "destination-profile"
{
    "DeliveryStreamDescription": {
        "DeliveryStreamName": "backend-cw-logs-to-s3",
        "DeliveryStreamARN": "arn:aws:firehose:ap-northeast-1:333333333333:deliverystream/backend-cw-logs-to-s3",
        "DeliveryStreamStatus": "ACTIVE",
        "DeliveryStreamEncryptionConfiguration": {
            "Status": "DISABLED"
        },
        "DeliveryStreamType": "DirectPut",
        "VersionId": "1",
        "CreateTimestamp": "2025-10-31T14:10:20.644000+08:00",
        "Destinations": [
            {
                "DestinationId": "destinationId-000000000001",
                "S3DestinationDescription": {
                    "RoleARN": "arn:aws:iam::333333333333:role/backend_firehose_delivery_role",
                    "BucketARN": "arn:aws:s3:::central-backend-logs-bucket",
                    "Prefix": "backend-logs/",
                    "BufferingHints": {
                        "SizeInMBs": 5,
                        "IntervalInSeconds": 300
                    },
                    "CompressionFormat": "GZIP",
                    "EncryptionConfiguration": {
                        "KMSEncryptionConfig": {
                            "AWSKMSKeyARN": "arn:aws:kms:ap-northeast-2:333333333333:key/937e5e20-0495-4a6a-926a-7de01a589d34"
                        }
                    },
                    "CloudWatchLoggingOptions": {
                        "Enabled": false
                    }
                },
                "ExtendedS3DestinationDescription": {
                    "RoleARN": "arn:aws:iam::333333333333:role/backend_firehose_delivery_role",
                    "BucketARN": "arn:aws:s3:::central-backend-logs-bucket",
                    "Prefix": "backend-logs/",
                    "BufferingHints": {
                        "SizeInMBs": 5,
                        "IntervalInSeconds": 300
                    },
                    "CompressionFormat": "GZIP",
                    "EncryptionConfiguration": {
                        "KMSEncryptionConfig": {
                            "AWSKMSKeyARN": "arn:aws:kms:ap-northeast-2:333333333333:key/937e5e20-0495-4a6a-926a-7de01a589d34"
                        }
                    },
                    "CloudWatchLoggingOptions": {
                        "Enabled": false
                    },
                    "ProcessingConfiguration": {
                        "Enabled": false,
                        "Processors": []
                    },
                    "S3BackupMode": "Disabled",
                    "DataFormatConversionConfiguration": {
                        "Enabled": false
                    },
                    "FileExtension": "",
                    "CustomTimeZone": "UTC"
                }
            }
        ],
        "HasMoreDestinations": false
    }
}
```


## Key Features

### Multi-Account Setup
- **Frontend Account**: Runs frontend EC2 instances and generates logs
- **Backend Account**: Runs backend EC2 instances and generates logs
- **Destination Account**: Stores all logs in centralized S3 buckets with encryption

### Multi-Region Support
- **Frontend Region**: ap-southeast-1 (Singapore)
- **Backend Region**: ap-northeast-1 (Tokyo)
- **HCP Region**: ap-southeast-1 (Singapore)

### Security Features
- **KMS Encryption**: Separate KMS keys for frontend and backend S3 encryption
- **IAM Roles**: Least privilege access with specific roles for each service
- **VPC Endpoints**: Private connectivity for SSM services
- **Cross-Account Permissions**: Secure cross-account log delivery

### Log Processing Pipeline
1. **EC2 Instances** generate SSM session logs
2. **CloudWatch Logs** collects logs in respective log groups
3. **Subscription Filters** forward logs to cross-account destinations
4. **Kinesis Data Firehose** processes and delivers logs to S3
5. **S3 Buckets** store encrypted logs with organized prefixes

## Important ARNs and Resources
Based on the deployment outputs:

### Frontend Environment
- **CloudWatch Destination**: `arn:aws:logs:ap-southeast-1:111111111111:destination:frontend-cw-to-firehose-central-frontend-logs-bucket`
- **Firehose Stream**: `arn:aws:firehose:ap-southeast-1:111111111111:deliverystream/frontend-cw-logs-to-s3`
- **S3 Bucket**: `central-frontend-logs-bucket`
- **KMS Key**: `arn:aws:kms:ap-northeast-2:111111111111:key/a2131ff4-1b9b-483e-b3b9-588e5296cab5`

### Backend Environment
- **CloudWatch Destination**: `arn:aws:logs:ap-northeast-1:2222222222222:destination:backend-cw-to-firehose-central-backend-logs-bucket`
- **Firehose Stream**: `arn:aws:firehose:ap-northeast-1:2222222222222:deliverystream/backend-cw-logs-to-s3`
- **S3 Bucket**: `central-backend-logs-bucket` 
- **KMS Key**: `arn:aws:kms:ap-northeast-2:2222222222222:key/fbcd81cf-38bb-4249-b004-93c9de2cc316`

# Troubleshooting

### 1. Firehose Streams Not Visible in Console

**Issue**: Can't see Kinesis Data Firehose delivery streams in AWS Console

**Solution**: Check the correct account and region:
- **Account**: 333333333333 (destination account)
- **Frontend Firehose**: ap-southeast-1 region
- **Backend Firehose**: ap-northeast-1 region
- **Console Path**: AWS Console → Kinesis → Data Firehose → Delivery streams

### 2. VPC Peering Status "PENDING_ACCEPTANCE"

**Issue**: VPC peering connections show pending status

**Solution**: Accept peering connections in the AWS Console or via CLI:
```bash
# Accept HCP peering (run in respective accounts)
aws ec2 accept-vpc-peering-connection --vpc-peering-connection-id pcx-0b17f17f8359ba99c --profile frontend-profile
aws ec2 accept-vpc-peering-connection --vpc-peering-connection-id pcx-0f9048bfc2c95706b --profile backend-profile

# Accept inter-VPC peering
aws ec2 accept-vpc-peering-connection --vpc-peering-connection-id pcx-06c23a3bb8aaec754 --profile backend-profile
```

### 3. SSM Session Manager Connection Issues

**Issue**: Cannot connect via Session Manager

**Check**:
1. **Instance State**: Ensure instances are running
2. **SSM Agent**: Verify SSM agent is installed and running
3. **IAM Permissions**: Check instance profile has SSM permissions
4. **VPC Endpoints**: Verify SSM VPC endpoints are accessible

### 4. No Logs in S3

**Issue**: Logs not appearing in S3 buckets

**Troubleshooting Steps**:
1. **Generate Logs**: Start SSM sessions to create log entries
2. **Check Log Groups**: Verify logs appear in CloudWatch first
3. **Wait Time**: Firehose has a 5-15 minute delay for delivery
4. **Check Firehose Errors**: Look for delivery failures in Firehose monitoring
5. **Verify Permissions**: Ensure Firehose can write to S3 and use KMS

### 5. Cross-Account Permission Issues

**Issue**: CloudWatch Logs destination policy errors

**Solution**: Verify account IDs in terraform.tfvars match your actual accounts:
```hcl
frontend_account_id = "111111111111"  # Your actual frontend account
backend_account_id  = "222222222222"  # Your actual backend account
source_account_id   = "333333333333"  # Used for destination policies
```

## Monitoring and Maintenance

### CloudWatch Metrics to Monitor
- **Firehose Delivery**: Success/failure rates
- **S3 Bucket Size**: Monitor storage costs
- **VPC Flow Logs**: Network traffic patterns
- **SSM Session Activity**: User access patterns

### Regular Maintenance
- **Rotate KMS Keys**: Consider key rotation policies
- **Review IAM Policies**: Audit permissions regularly  
- **Monitor Costs**: Track S3 storage and data transfer costs
- **Update AMIs**: Keep EC2 instances updated

## Cost Optimization

- **S3 Storage Class**: Consider transitioning old logs to IA/Glacier
- **Firehose Buffering**: Adjust buffer size/interval for cost vs latency
- **Log Retention**: Set appropriate CloudWatch log retention periods
- **VPC Endpoints**: Reduce NAT Gateway costs with private connectivity

## Clean Up

To destroy all resources:

```bash
terraform destroy --auto-approve
```

**Note**: Ensure S3 buckets are empty before destruction if `force_destroy_bucket = false`.

## Support and Contributing

This is a production-ready template for enterprise log management across AWS accounts. 

For issues or questions:
1. Check the troubleshooting section above
2. Review Terraform state: `terraform state list | grep <resource-type>`
3. Check AWS CloudTrail for API errors
4. Verify account permissions and profiles

## Security Considerations

- **Least Privilege**: All IAM roles follow least privilege principles
- **Encryption**: All data is encrypted in transit and at rest
- **Network Isolation**: Private subnets with VPC endpoints
- **Audit Trail**: All API calls logged via CloudTrail
- **Cross-Account**: Secure cross-account access with explicit permissions


## License
This project is provided as-is for educational and production use. Adapt as needed for your organization's requirements.