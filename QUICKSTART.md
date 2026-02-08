# Quick Start - Zero Trust AI Factory on AWS

Get your Zero Trust AI Factory up and running in 30 minutes.

## Prerequisites Checklist

- [ ] AWS account with admin access
- [ ] AWS CLI v2 installed and configured
- [ ] Terraform >= 1.9.0 installed
- [ ] Request Bedrock model access (can be done while deploying)

## 5-Minute Deploy

### 1. Configure AWS Credentials

```bash
export AWS_ACCESS_KEY_ID="your-key"
export AWS_SECRET_ACCESS_KEY="your-secret"
export AWS_DEFAULT_REGION="us-east-1"
```

### 2. Initialize and Deploy

```bash
# Initialize Terraform
terraform init

# Deploy with default settings
terraform apply -auto-approve
```

This deploys the complete infrastructure with sensible defaults:
- VPC: 10.0.0.0/16
- Region: us-east-1
- Environment: prod
- OpenSearch: 3 × r6g.large.search nodes
- All security features enabled

Deployment takes ~20-25 minutes.

## Post-Deployment (5 minutes)

### 1. Get Outputs

```bash
terraform output
```

Save these values - you'll need them.

### 2. Request Bedrock Model Access

While infrastructure deploys, request model access:

1. Open [Bedrock Console](https://console.aws.amazon.com/bedrock)
2. Click "Model access" → "Manage model access"
3. Select models you want:
   - Anthropic Claude 3 Sonnet (recommended)
   - Amazon Titan Embeddings
   - Meta Llama 3
4. Submit request (instant approval for most)

### 3. Create SageMaker User

```bash
DOMAIN_ID=$(terraform output -raw sagemaker_domain_id)
ROLE_ARN=$(terraform output -raw sagemaker_execution_role_arn)

aws sagemaker create-user-profile \
  --domain-id $DOMAIN_ID \
  --user-profile-name admin \
  --user-settings ExecutionRole=$ROLE_ARN
```

### 4. Access SageMaker Studio

```bash
aws sagemaker create-presigned-domain-url \
  --domain-id $DOMAIN_ID \
  --user-profile-name admin \
  --expires-in-seconds 43200
```

Copy the URL and open in your browser.

## First AI Workflow (10 minutes)

### Test Bedrock (Python)

Create `test_bedrock.py`:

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
            {"role": "user", "content": "Explain Zero Trust security in 3 sentences."}
        ]
    })
)

result = json.loads(response['body'].read())
print(result['content'][0]['text'])
```

Run it:
```bash
python test_bedrock.py
```

Expected output: Claude explains Zero Trust.

### Store Model Metadata (Python)

Create `store_metadata.py`:

```python
import boto3
from datetime import datetime

dynamodb = boto3.resource('dynamodb', region_name='us-east-1')
table = dynamodb.Table('ai-factory-prod-ai-metadata')

table.put_item(
    Item={
        'ModelId': 'claude-3-sonnet',
        'Version': '1.0.0',
        'Status': 'ACTIVE',
        'Description': 'Anthropic Claude 3 Sonnet via Bedrock',
        'Provider': 'Bedrock',
        'CreatedAt': datetime.utcnow().isoformat()
    }
)

print("✓ Model metadata stored in DynamoDB")
```

Run it:
```bash
python store_metadata.py
```

### Upload Training Data (CLI)

```bash
# Get bucket name
S3_DATA=$(terraform output -json s3_bucket_names | jq -r '.training_data')

# Create sample data
echo "Sample training data" > sample.txt

# Upload
aws s3 cp sample.txt s3://$S3_DATA/samples/
```

### Vector Search with OpenSearch (Python)

Create `test_opensearch.py`:

```python
from opensearchpy import OpenSearch, RequestsHttpConnection
from requests_aws4auth import AWS4Auth
import boto3

# Get OpenSearch endpoint
session = boto3.Session()
credentials = session.get_credentials()

awsauth = AWS4Auth(
    credentials.access_key_id,
    credentials.secret_access_key,
    'us-east-1',
    'es',
    session_token=credentials.token
)

# Get endpoint from Terraform output
# endpoint = "your-opensearch-endpoint.us-east-1.es.amazonaws.com"

client = OpenSearch(
    hosts=[{'host': endpoint, 'port': 443}],
    http_auth=awsauth,
    use_ssl=True,
    verify_certs=True,
    connection_class=RequestsHttpConnection
)

# Create index
client.indices.create('ai-vectors', body={
    "settings": {
        "index.knn": True
    },
    "mappings": {
        "properties": {
            "embedding": {
                "type": "knn_vector",
                "dimension": 1536
            },
            "text": {"type": "text"}
        }
    }
})

print("✓ OpenSearch index created")
```

## Monitoring (5 minutes)

### View CloudWatch Logs

```bash
# View recent logs
aws logs tail /aws/sagemaker/ai-factory-prod --follow
```

### Check Security Findings

```bash
# GuardDuty findings
DETECTOR_ID=$(terraform output -raw guardduty_detector_id)
aws guardduty list-findings --detector-id $DETECTOR_ID

# Security Hub findings
aws securityhub get-findings \
  --filters '{"SeverityLabel":[{"Value":"HIGH","Comparison":"EQUALS"}]}' \
  --max-items 5
```

### View CloudTrail Events

```bash
aws cloudtrail lookup-events \
  --max-items 10 \
  --query 'Events[*].[EventTime,EventName,Username]' \
  --output table
```

## Common Commands

### View All Resources

```bash
# S3 buckets
terraform output s3_bucket_names

# DynamoDB tables
terraform output dynamodb_table_names

# VPC details
terraform output vpc_id

# Security groups
terraform output security_group_ids
```

### Subscribe to Security Alerts

```bash
SNS_TOPIC=$(terraform output -raw security_alerts_topic_arn)

aws sns subscribe \
  --topic-arn $SNS_TOPIC \
  --protocol email \
  --notification-endpoint your-email@example.com
```

Confirm subscription via email.

### Check Costs

```bash
# Current month costs
aws ce get-cost-and-usage \
  --time-period Start=$(date -d "$(date +%Y-%m-01)" +%Y-%m-%d),End=$(date +%Y-%m-%d) \
  --granularity MONTHLY \
  --metrics BlendedCost \
  --group-by Type=SERVICE
```

## Next Steps

1. **Read the docs:**
   - [README.md](./README.md) - Overview
   - [ARCHITECTURE.md](./ARCHITECTURE.md) - Deep dive
   - [DEPLOYMENT.md](./DEPLOYMENT.md) - Full deployment guide

2. **Secure your setup:**
   - Enable MFA for root account
   - Create IAM users for team members
   - Subscribe to security alert SNS topic

3. **Customize:**
   - Edit `terraform.tfvars` for your requirements
   - Adjust OpenSearch instance size if needed
   - Add more DynamoDB tables as needed

4. **Build AI apps:**
   - Connect your application to Bedrock
   - Use SageMaker for custom models
   - Store embeddings in OpenSearch

## Troubleshooting

### Bedrock Access Denied
**Problem:** `AccessDeniedException` when calling Bedrock

**Solution:** Request model access in Bedrock console, wait for approval

### OpenSearch Red Status
**Problem:** Cluster shows red health

**Solution:** Wait 5-10 minutes for cluster initialization, check CloudWatch logs

### SageMaker Studio 403 Error
**Problem:** Can't access Studio

**Solution:** Verify user profile created, check IAM role permissions

### Terraform Apply Fails
**Problem:** Resource creation fails

**Solution:** Check AWS service quotas, verify credentials, review error message

## Cost Management

### Estimated Monthly Cost: ~$615

**Breakdown:**
- OpenSearch: ~$500 (biggest component)
- VPC Endpoints: ~$50
- Everything else: ~$65

**To reduce costs:**
- Use smaller OpenSearch instances (r6g.medium)
- Reduce OpenSearch node count (2 instead of 3)
- Adjust CloudWatch log retention (7 days instead of 30)

**Note:** This excludes:
- Bedrock usage (pay-per-token)
- SageMaker compute (pay-per-hour)

## Cleanup

### Delete Everything

```bash
# WARNING: Deletes all data!
terraform destroy -auto-approve
```

## Support

- [AWS Documentation](https://docs.aws.amazon.com)
- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [Amazon Bedrock User Guide](https://docs.aws.amazon.com/bedrock/)
- [SageMaker Developer Guide](https://docs.aws.amazon.com/sagemaker/)

## Summary

You now have:
- A secure, Zero Trust AI infrastructure on AWS
- Private connectivity to all services
- Encrypted data at rest and in transit
- Comprehensive monitoring and compliance
- Ready to build AI applications

**Total setup time:** ~30 minutes

**Next:** Start building your AI applications with confidence that security is handled.
