# Zero Trust Enterprise AI Factory on AWS

Production-grade infrastructure for building secure, scalable AI systems on AWS using Terraform.

## Architecture Overview

This AWS AI Factory implements a **5-layer Zero Trust architecture** with defense in depth:

```
Layer 5: Security & Observability → CloudTrail • GuardDuty • Security Hub
Layer 4: Application             → Bedrock • SageMaker • OpenSearch
Layer 3: Data                    → S3 • DynamoDB • Backups
Layer 2: Platform                → KMS • IAM • VPC Endpoints
Layer 1: Network                 → VPC • Private Subnets • Security Groups
```

**Security Principles:**
- **No public access** to any service
- **Private connectivity** through VPC endpoints (AWS PrivateLink)
- **Customer-managed encryption** for all data at rest (KMS CMK)
- **IAM roles** instead of long-lived credentials
- **Comprehensive monitoring** and audit logging
- **Multi-AZ deployment** for high availability

[📖 View Detailed Layer Documentation](./ARCHITECTURE_LAYERS.md)

## AWS Service Mapping

| Azure Service | AWS Equivalent | Purpose |
|--------------|----------------|---------|
| Azure AI Foundry | Amazon Bedrock + SageMaker | Foundation models & ML platform |
| Azure AI Services | Amazon Bedrock | Managed foundation models |
| Azure AI Search | Amazon OpenSearch Service | Vector search & semantic search |
| Cosmos DB | Amazon DynamoDB | NoSQL database |
| Azure Storage | Amazon S3 | Object storage |
| Azure Key Vault | AWS KMS + Secrets Manager | Encryption & secrets |
| Managed Identity | IAM Roles | Identity without credentials |
| Private Endpoints | VPC Endpoints (PrivateLink) | Private connectivity |
| NSGs | Security Groups | Network access control |
| Azure Monitor | CloudWatch + CloudTrail | Observability & audit |
| Microsoft Defender | GuardDuty + Security Hub | Threat detection |

## Infrastructure Components

### 1. Network Infrastructure (Zero Trust)
- **VPC** with private and endpoint subnets across 3 AZs
- **Private subnets** for AI workloads (no internet access)
- **Endpoint subnets** for VPC endpoints (PrivateLink)
- **Security Groups** with deny-by-default rules
- **VPC Flow Logs** for network monitoring

### 2. Storage Layer
- **S3 Buckets** for AI models, training data, processed data, and logs
  - Block all public access
  - Server-side encryption with CMK
  - Versioning enabled
  - HTTPS-only access enforced
  - Lifecycle policies for cost optimization
  - GuardDuty S3 protection enabled

### 3. Database Layer
- **DynamoDB Tables**
  - `ai-metadata`: Model metadata and versioning
  - `training-jobs`: Training job tracking
  - `inference-logs`: Inference request audit trail
  - Encryption at rest with CMK
  - Point-in-time recovery enabled
  - DynamoDB Streams for change tracking

### 4. AI/ML Services
- **Amazon Bedrock**: Managed foundation models (Claude, Titan, Llama, etc.)
- **Amazon SageMaker**: Model training, deployment, and MLOps
  - SageMaker Domain for Studio access
  - VPC-only deployment (no internet)
  - Encrypted storage with CMK
  - IAM role-based access

### 5. Vector Search
- **Amazon OpenSearch Service**
  - 3-node cluster with dedicated masters
  - Multi-AZ deployment for 99.9% SLA
  - Encryption at rest and in transit
  - Fine-grained access control (IAM)
  - Audit logging to CloudWatch

### 6. Private Connectivity
- **VPC Endpoints** for AWS services:
  - S3 (Gateway Endpoint)
  - DynamoDB (Gateway Endpoint)
  - Bedrock Runtime (Interface Endpoint)
  - SageMaker API & Runtime (Interface Endpoints)
  - CloudWatch Logs & Monitoring
  - Secrets Manager, KMS
  - ECR (for container images)

### 7. Encryption (Customer-Managed Keys)
- **AWS KMS** with separate keys for:
  - S3 data encryption
  - DynamoDB encryption
  - CloudWatch Logs encryption
  - Secrets Manager encryption
  - OpenSearch encryption
  - SageMaker encryption
- Automatic key rotation enabled
- 30-day deletion window

### 8. Security & Compliance
- **AWS CloudTrail**: Full audit trail of API calls
  - Multi-region trail
  - Log file validation
  - Data event logging for S3 and DynamoDB
  - CloudWatch Insights for anomaly detection
- **AWS GuardDuty**: Threat detection
  - S3 protection enabled
  - Kubernetes audit log analysis
- **AWS Security Hub**: Compliance monitoring
  - CIS AWS Foundations Benchmark
  - AWS Foundational Security Best Practices
- **CloudWatch Alarms**: Security monitoring
  - Unauthorized API calls
  - Root account usage
  - DynamoDB throttling

## Deployment

### Prerequisites
- Terraform >= 1.9.0
- AWS CLI configured
- AWS credentials with appropriate permissions

### Quick Start

```bash
# Initialize Terraform
terraform init

# Review the plan
terraform plan

# Deploy infrastructure
terraform apply

# View outputs
terraform output
```

### Configuration

Create a `terraform.tfvars` file:

```hcl
aws_region   = "us-east-1"
environment  = "prod"
project_name = "ai-factory"

# VPC configuration
vpc_cidr = "10.0.0.0/16"

# Security
enable_guardduty    = true
enable_security_hub = true
kms_key_rotation_enabled = true

# Storage
s3_versioning_enabled = true
dynamodb_point_in_time_recovery = true

# OpenSearch
opensearch_instance_type  = "r6g.large.search"
opensearch_instance_count = 3
opensearch_volume_size    = 100

# Logging
cloudwatch_log_retention_days = 30
```

## Security Best Practices Implemented

### 1. Zero Trust Networking
- All services deployed in private subnets
- No direct internet access
- VPC endpoints for AWS service communication
- Security groups with least privilege

### 2. Encryption Everywhere
- Customer-managed KMS keys for all services
- Automatic key rotation enabled
- Encryption in transit (TLS 1.2+)
- Encryption at rest for all storage

### 3. Identity Without Secrets
- IAM roles for service-to-service authentication
- No long-lived credentials
- Least privilege access policies
- IAM policies scoped to specific resources

### 4. Audit and Compliance
- CloudTrail for all API activity
- VPC Flow Logs for network traffic
- GuardDuty for threat detection
- Security Hub for compliance monitoring
- CloudWatch Logs with encryption

### 5. Data Protection
- S3 bucket policies enforcing HTTPS-only
- Block all public access on S3
- Versioning enabled for data recovery
- Lifecycle policies for retention
- GuardDuty S3 protection

### 6. High Availability
- Multi-AZ deployment for all services
- OpenSearch with 3 replicas
- DynamoDB with on-demand scaling
- Automated backups and snapshots

## Cost Optimization

The infrastructure includes several cost optimization features:

- **S3 Lifecycle Policies**: Automatic transition to cheaper storage classes
- **DynamoDB On-Demand**: Pay-per-request pricing
- **Gateway Endpoints**: Free VPC endpoints for S3 and DynamoDB
- **CloudWatch Log Retention**: Configurable retention periods
- **Spot Instances**: Can be enabled for SageMaker training jobs

## Accessing Services

All services are private and accessible only through:

1. **VPC resources** (EC2, Lambda, ECS, etc.)
2. **VPN or Direct Connect** to the VPC
3. **AWS SSM Session Manager** for bastion-less access

To access SageMaker Studio:
```bash
aws sagemaker create-presigned-domain-url \
  --domain-id <domain-id> \
  --user-profile-name <profile-name>
```

To access OpenSearch Dashboards:
```bash
# Use SSH tunnel through EC2 bastion or SSM Session Manager
aws ssm start-session --target <instance-id> \
  --document-name AWS-StartPortForwardingSessionToRemoteHost \
  --parameters '{"portNumber":["443"],"localPortNumber":["9200"],"host":["<opensearch-endpoint>"]}'
```

## Monitoring and Observability

### CloudWatch Dashboards
Create custom dashboards for:
- SageMaker training job metrics
- Bedrock model invocation latency
- OpenSearch cluster health
- DynamoDB capacity and throttling
- S3 request metrics

### CloudWatch Alarms
Pre-configured alarms for:
- Unauthorized API calls
- Root account usage
- DynamoDB read/write throttling
- OpenSearch cluster health

### CloudTrail Insights
Automatic detection of:
- Unusual API call rate
- Unusual error rate
- Service control policy violations

## Extending the Architecture

### Adding a New Model
1. Upload model artifacts to S3 (`ai_models` bucket)
2. Create metadata entry in DynamoDB (`ai_metadata` table)
3. Deploy SageMaker endpoint or use Bedrock API

### Integrating with Applications
```python
import boto3

# Use SageMaker runtime
sagemaker = boto3.client('sagemaker-runtime')
response = sagemaker.invoke_endpoint(
    EndpointName='your-endpoint',
    Body=json.dumps(payload)
)

# Use Bedrock
bedrock = boto3.client('bedrock-runtime')
response = bedrock.invoke_model(
    modelId='anthropic.claude-v2',
    body=json.dumps(payload)
)
```

### Adding Vector Search
```python
from opensearchpy import OpenSearch, RequestsHttpConnection
from requests_aws4auth import AWS4Auth

# Create OpenSearch client with IAM auth
service = 'es'
credentials = boto3.Session().get_credentials()
awsauth = AWS4Auth(credentials.access_key, credentials.secret_key,
                   region, service, session_token=credentials.token)

client = OpenSearch(
    hosts=[{'host': opensearch_endpoint, 'port': 443}],
    http_auth=awsauth,
    use_ssl=True,
    verify_certs=True,
    connection_class=RequestsHttpConnection
)
```

## Cleanup

To destroy all resources:

```bash
# WARNING: This will delete all data!
terraform destroy
```

Note: S3 buckets with versioning may require manual deletion of all versions before Terraform can destroy them.

## Compliance

This architecture aligns with:
- **CIS AWS Foundations Benchmark v1.4.0**
- **AWS Well-Architected Framework**
- **NIST Cybersecurity Framework**
- **SOC 2 Type II** requirements
- **GDPR** data protection principles
- **HIPAA** security requirements (with additional controls)

## Support and Maintenance

### Terraform State Management
Consider using:
- S3 backend with DynamoDB locking
- HCP Terraform for team collaboration
- Terraform Cloud for CI/CD integration

### Drift Detection
Run regularly:
```bash
terraform plan -detailed-exitcode
```

### Security Scanning
Use tools like:
- `tfsec` for static analysis
- `checkov` for policy-as-code
- AWS Config for runtime compliance

## License

This infrastructure code is provided as-is for reference and education.

## Contributing

Contributions welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Run `terraform fmt` and `terraform validate`
4. Submit a pull request

---

**Built with Zero Trust principles. Secured by default. Ready for production.**
