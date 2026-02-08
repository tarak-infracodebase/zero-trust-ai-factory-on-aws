# Deployment Guide - Zero Trust AI Factory on AWS

This guide walks you through deploying the complete Zero Trust AI Factory infrastructure on AWS.

## Prerequisites

### Required Tools
- Terraform >= 1.9.0
- AWS CLI v2
- Git

### AWS Account Requirements
- AWS account with appropriate permissions
- IAM user or role with permissions for:
  - VPC, EC2, Security Groups
  - S3, DynamoDB
  - SageMaker, Bedrock
  - OpenSearch
  - KMS, Secrets Manager
  - CloudWatch, CloudTrail
  - GuardDuty, Security Hub

### Service Quotas
Verify your AWS service quotas for:
- VPC endpoints (default: 50 per VPC)
- OpenSearch instances (varies by instance type)
- SageMaker instances
- S3 buckets (default: 100 per account)

## Pre-Deployment Steps

### 1. Clone or Download the Code

```bash
git clone <your-repo-url>
cd ai-factory
```

### 2. Configure AWS Credentials

Option A: Environment Variables
```bash
export AWS_ACCESS_KEY_ID="your-access-key"
export AWS_SECRET_ACCESS_KEY="your-secret-key"
export AWS_DEFAULT_REGION="us-east-1"
```

Option B: AWS CLI Profile
```bash
aws configure --profile ai-factory
export AWS_PROFILE=ai-factory
```

### 3. Request Bedrock Model Access

Amazon Bedrock requires explicit model access. Request access through the AWS Console:

1. Navigate to Amazon Bedrock console
2. Click "Model access" in the left sidebar
3. Request access to desired models:
   - Anthropic Claude (v2, v3)
   - Amazon Titan
   - Meta Llama 2/3
   - Cohere Command
   - AI21 Jurassic

Access typically granted within minutes to hours.

### 4. Review Cost Estimates

Approximate monthly costs (us-east-1, moderate usage):

| Service | Configuration | Est. Monthly Cost |
|---------|--------------|-------------------|
| VPC | 1 VPC, 6 subnets | $0 |
| VPC Endpoints (Interface) | 7 endpoints | ~$50 |
| S3 | 4 buckets, 100 GB | ~$3 |
| DynamoDB | On-demand, 3 tables | ~$1-10 |
| OpenSearch | r6g.large.search × 3 | ~$500 |
| SageMaker Domain | Studio (no compute) | ~$0 |
| KMS | 6 keys | ~$6 |
| CloudWatch Logs | 10 GB/month | ~$5 |
| CloudTrail | Data events enabled | ~$10 |
| GuardDuty | Standard | ~$30 |
| Security Hub | Standard | ~$10 |
| **Total** | | **~$615-624/month** |

**Note:** This excludes:
- SageMaker training/inference compute costs (pay-per-use)
- Bedrock model invocations (pay-per-token)
- Data transfer costs
- Additional S3 storage beyond 100 GB

## Deployment

### Step 1: Initialize Terraform

```bash
terraform init
```

This downloads required provider plugins (AWS, Random).

### Step 2: Create Variables File

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars`:

```hcl
aws_region   = "us-east-1"
environment  = "prod"
project_name = "ai-factory"

vpc_cidr = "10.0.0.0/16"

enable_guardduty    = true
enable_security_hub = true

opensearch_instance_type  = "r6g.large.search"
opensearch_instance_count = 3
opensearch_volume_size    = 100

cloudwatch_log_retention_days = 30
```

### Step 3: Validate Configuration

```bash
terraform fmt -check
terraform validate
```

### Step 4: Preview Changes

```bash
terraform plan -out=tfplan
```

Review the output carefully:
- ~60-70 resources will be created
- No resources should be destroyed (clean slate)
- Check for any warnings or errors

### Step 5: Deploy Infrastructure

```bash
terraform apply tfplan
```

Deployment takes approximately **20-30 minutes**, primarily due to:
- OpenSearch cluster provisioning (~15 min)
- SageMaker Domain creation (~5 min)
- VPC endpoint creation (~5 min)

### Step 6: Verify Deployment

```bash
# View outputs
terraform output

# Verify VPC
aws ec2 describe-vpcs --filters "Name=tag:Project,Values=ai-factory"

# Verify S3 buckets
aws s3 ls | grep ai-factory

# Verify DynamoDB tables
aws dynamodb list-tables | grep ai-factory

# Verify OpenSearch domain
aws opensearch describe-domain --domain-name ai-factory-prod-search

# Verify SageMaker domain
aws sagemaker list-domains
```

## Post-Deployment Configuration

### 1. Create SageMaker User Profile

```bash
DOMAIN_ID=$(terraform output -raw sagemaker_domain_id)

aws sagemaker create-user-profile \
  --domain-id $DOMAIN_ID \
  --user-profile-name admin \
  --user-settings ExecutionRole=$(terraform output -raw sagemaker_execution_role_arn)
```

### 2. Access SageMaker Studio

```bash
# Generate presigned URL (valid for 12 hours)
aws sagemaker create-presigned-domain-url \
  --domain-id $DOMAIN_ID \
  --user-profile-name admin
```

Copy the URL and open in your browser.

### 3. Configure OpenSearch Dashboards Access

OpenSearch is deployed in private subnets. Access options:

**Option A: SSM Session Manager Port Forwarding**

```bash
# Launch an EC2 instance in the private subnet (one-time)
SUBNET_ID=$(terraform output -json private_subnet_ids | jq -r '.[0]')
SG_ID=$(terraform output -json security_group_ids | jq -r '.ai_workloads')

aws ec2 run-instances \
  --image-id ami-0c02fb55b12345678 \
  --instance-type t3.micro \
  --subnet-id $SUBNET_ID \
  --security-group-ids $SG_ID \
  --iam-instance-profile Name=SSMInstanceProfile \
  --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=opensearch-bastion}]'

# Port forward through SSM
INSTANCE_ID=<instance-id>
OPENSEARCH_ENDPOINT=$(terraform output -raw opensearch_domain_endpoint)

aws ssm start-session \
  --target $INSTANCE_ID \
  --document-name AWS-StartPortForwardingSessionToRemoteHost \
  --parameters "{\"portNumber\":[\"443\"],\"localPortNumber\":[\"9200\"],\"host\":[\"$OPENSEARCH_ENDPOINT\"]}"
```

Then access OpenSearch at `https://localhost:9200/_dashboards`

**Option B: VPN or Direct Connect**

Set up AWS Client VPN or Direct Connect to access the VPC directly.

### 4. Upload Initial Data to S3

```bash
# Get bucket names
S3_MODELS=$(terraform output -json s3_bucket_names | jq -r '.ai_models')
S3_DATA=$(terraform output -json s3_bucket_names | jq -r '.training_data')

# Upload model artifacts
aws s3 cp ./models/ s3://$S3_MODELS/ --recursive

# Upload training data
aws s3 cp ./data/ s3://$S3_DATA/ --recursive
```

### 5. Create DynamoDB Sample Data

```python
import boto3
import json

dynamodb = boto3.resource('dynamodb')
table = dynamodb.Table('ai-factory-prod-ai-metadata')

# Insert sample model metadata
table.put_item(
    Item={
        'ModelId': 'claude-v3-sonnet',
        'Version': '1.0.0',
        'Status': 'ACTIVE',
        'Description': 'Claude 3 Sonnet via Bedrock',
        'CreatedAt': '2024-01-15T10:00:00Z'
    }
)
```

### 6. Test Bedrock Access

```python
import boto3
import json

bedrock = boto3.client('bedrock-runtime', region_name='us-east-1')

response = bedrock.invoke_model(
    modelId='anthropic.claude-3-sonnet-20240229-v1:0',
    body=json.dumps({
        "anthropic_version": "bedrock-2023-05-31",
        "max_tokens": 1024,
        "messages": [
            {"role": "user", "content": "Hello, Claude!"}
        ]
    })
)

result = json.loads(response['body'].read())
print(result['content'][0]['text'])
```

## Monitoring and Observability

### CloudWatch Dashboards

Create a custom dashboard:

```bash
aws cloudwatch put-dashboard \
  --dashboard-name AIFactory \
  --dashboard-body file://dashboard.json
```

### CloudWatch Alarms

Pre-configured alarms are deployed for:
- Unauthorized API calls
- Root account usage
- DynamoDB throttling
- OpenSearch cluster health

Subscribe to SNS topic for alerts:

```bash
SNS_TOPIC=$(terraform output -raw security_alerts_topic_arn)

aws sns subscribe \
  --topic-arn $SNS_TOPIC \
  --protocol email \
  --notification-endpoint your-email@example.com
```

### CloudTrail Logs

View recent API activity:

```bash
aws cloudtrail lookup-events \
  --max-items 10 \
  --query 'Events[*].[EventTime,EventName,Username]' \
  --output table
```

## Security Hardening

### Enable MFA for AWS Account

```bash
# Enable MFA delete for S3 buckets
aws s3api put-bucket-versioning \
  --bucket <bucket-name> \
  --versioning-configuration Status=Enabled,MFADelete=Enabled \
  --mfa "arn:aws:iam::ACCOUNT-ID:mfa/root-account-mfa-device XXXXXX"
```

### Review Security Hub Findings

```bash
aws securityhub get-findings \
  --filters '{"SeverityLabel":[{"Value":"CRITICAL","Comparison":"EQUALS"}]}' \
  --max-items 10
```

### Review GuardDuty Findings

```bash
DETECTOR_ID=$(terraform output -raw guardduty_detector_id)

aws guardduty list-findings \
  --detector-id $DETECTOR_ID \
  --finding-criteria '{"Criterion":{"severity":{"Gte":7}}}'
```

## Troubleshooting

### OpenSearch Domain Creation Fails

**Error:** "Service-linked role not found"

**Solution:**
```bash
aws iam create-service-linked-role --aws-service-name es.amazonaws.com
terraform apply
```

### VPC Endpoint Creation Fails

**Error:** "Endpoint limit exceeded"

**Solution:** Request quota increase:
```bash
aws service-quotas request-service-quota-increase \
  --service-code vpc \
  --quota-code L-29B6F2EB \
  --desired-value 100
```

### SageMaker Studio Access Denied

**Error:** "User not authorized"

**Solution:** Verify IAM role has SageMaker permissions:
```bash
aws iam get-role-policy \
  --role-name ai-factory-prod-sagemaker-role \
  --policy-name ai-factory-prod-sagemaker-s3-policy
```

### Bedrock Model Access Denied

**Error:** "Model access denied"

**Solution:** Request model access through AWS Console:
1. Bedrock → Model access
2. Select desired models
3. Submit request
4. Wait for approval (usually instant)

## Maintenance

### Rotate KMS Keys

```bash
# KMS keys are set to auto-rotate annually
# Verify rotation status
aws kms get-key-rotation-status --key-id <key-id>
```

### Update OpenSearch

```bash
# Update OpenSearch version in variables.tf
# Then apply changes
terraform apply
```

### Backup Strategy

Automated backups are enabled:
- **DynamoDB:** Point-in-time recovery (continuous)
- **OpenSearch:** Daily snapshots to S3
- **S3:** Versioning enabled

Manual backup:
```bash
# Export DynamoDB table
aws dynamodb export-table-to-point-in-time \
  --table-arn <table-arn> \
  --s3-bucket <backup-bucket> \
  --s3-prefix dynamodb-backups/
```

## Scaling

### Increase OpenSearch Capacity

Edit `terraform.tfvars`:
```hcl
opensearch_instance_count = 6
opensearch_instance_type  = "r6g.xlarge.search"
opensearch_volume_size    = 200
```

Apply changes:
```bash
terraform apply
```

### Add SageMaker Endpoints

Create a SageMaker endpoint:
```python
import boto3

sagemaker = boto3.client('sagemaker')

response = sagemaker.create_endpoint(
    EndpointName='my-model-endpoint',
    EndpointConfigName='my-model-config'
)
```

## Cleanup

### Destroy All Resources

**WARNING: This deletes all data!**

```bash
# Remove S3 object versions (required before destroy)
for BUCKET in $(terraform output -json s3_bucket_names | jq -r '.[]'); do
  aws s3api delete-objects \
    --bucket $BUCKET \
    --delete "$(aws s3api list-object-versions \
      --bucket $BUCKET \
      --query '{Objects: Versions[].{Key:Key,VersionId:VersionId}}' \
      --max-items 1000)"
done

# Destroy infrastructure
terraform destroy
```

## Support

For issues or questions:
1. Check AWS documentation
2. Review Terraform error messages
3. Check CloudWatch Logs for service-specific issues
4. Review Security Hub findings for compliance issues

## Next Steps

After deployment:
1. [Integrate with CI/CD pipeline](./docs/cicd.md)
2. [Deploy sample AI application](./examples/README.md)
3. [Configure monitoring dashboards](./docs/monitoring.md)
4. [Set up cost alerts](./docs/cost-management.md)

---

**Remember:** This is a production-grade Zero Trust architecture. Test thoroughly in a dev environment before deploying to production.
