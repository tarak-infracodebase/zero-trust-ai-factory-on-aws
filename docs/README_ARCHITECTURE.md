# Zero Trust AI Factory - Architecture Implementation

## Overview

This Terraform codebase implements the **Zero Trust AI Factory** architecture shown in `zero-trust-ai-factory.json`. The architecture is designed for enterprise-grade, private-by-default AI infrastructure on AWS.

---

## Architecture Diagram

The reference architecture diagram shows three planes:

1. **Governance & Identity Plane** (managed separately)
2. **Security & Compliance Plane** (implemented in this codebase)
3. **Zero Trust AI Factory** (implemented in this codebase)

![Architecture Diagram](zero-trust-ai-factory.json)

---

## Implementation Scope

### What This Terraform Code Implements

This codebase provisions a **single AI Factory workload account** with:

✓ **Security & Compliance Plane** (Layer 5):
- AWS Security Hub with CIS and AWS Foundational standards
- CloudTrail with CloudWatch Logs integration
- GuardDuty threat detection
- CloudWatch metric filters and alarms

✓ **Zero Trust AI Factory** (Layers 1-4):
- **Layer 1 - Network**: Private VPC with no internet access, VPC Flow Logs
- **Layer 1 - VPC Endpoints**: Bedrock, SageMaker, S3 gateway endpoints
- **Layer 2 - Platform Services**: KMS encryption keys with auto-rotation
- **Layer 3 - Data**: S3 buckets (SSE-KMS, versioned), DynamoDB tables (PITR)
- **Layer 4 - Application**: Bedrock runtime, SageMaker, OpenSearch (vector search)
- **Layer 5 - Security**: IAM roles (least privilege), security groups, CloudTrail

### What Is NOT Included (Managed Separately)

✗ **Governance & Identity Plane** - These are organization-level resources managed outside workload accounts:

- **AWS Organizations**: Multi-account structure and hierarchy
- **IAM Identity Center (AWS SSO)**: Centralized single sign-on and MFA
- **Service Control Policies (SCPs)**: Organization-wide guardrails

**Why separate?**
- AWS Organizations spans all accounts (managed at organization root)
- IAM Identity Center is a single organization-wide identity provider
- SCPs are applied at the organization or OU level
- These are typically managed by a central platform/cloud team
- Workload teams deploy into accounts governed by these controls

### Deployment Model

```
AWS Organization (managed separately)
├── Management Account
│   ├── AWS Organizations ← NOT in this Terraform
│   ├── IAM Identity Center ← NOT in this Terraform
│   └── Service Control Policies ← NOT in this Terraform
│
├── Security Account (managed separately)
│   ├── Aggregated Security Hub
│   ├── Centralized CloudTrail
│   └── Organization-wide GuardDuty
│
└── AI Factory Workload Account ← THIS TERRAFORM CODE
    ├── Security Hub (account-level)
    ├── CloudTrail (account-level)
    ├── GuardDuty (account-level)
    ├── Private VPC
    ├── VPC Endpoints
    ├── IAM Roles
    ├── KMS Keys
    ├── Bedrock
    ├── SageMaker
    ├── OpenSearch
    ├── S3 Buckets
    └── DynamoDB Tables
```

---

## Architecture Alignment

### Diagram Component → Code Mapping

| Diagram Component | Code Location | Notes |
|------------------|---------------|-------|
| **Governance & Identity Plane** | | |
| AWS Organizations | N/A | Managed at org level |
| IAM Identity Center | N/A | Managed at org level |
| Service Control Policies | N/A | Managed at org level |
| **Security & Compliance Plane** | | |
| Security Hub | `50-security.tf` | Account-level instance |
| CloudTrail | `50-security.tf` | Account-level trail |
| GuardDuty | `30-storage.tf` | Account-level detector |
| **Zero Trust AI Factory** | | |
| IAM Roles | Multiple files | Bedrock, SageMaker, etc. |
| KMS Keys | `20-kms.tf` | Separate keys per service |
| Private VPC | `10-network.tf` | No IGW, no NAT, no public subnets |
| VPC Endpoints | `11-vpc-endpoints.tf` | Bedrock, SageMaker, S3 |
| Bedrock | `40-bedrock.tf` | Foundation models |
| SageMaker | `41-sagemaker.tf` | Training and inference |
| OpenSearch | `42-opensearch.tf` | Vector search for RAG |
| S3 Buckets | `30-storage.tf` | Training data, models, logs |
| DynamoDB | `31-dynamodb.tf` | Metadata, jobs, logs |

---

## Zero Trust Principles in Code

### 1. Never Trust, Always Verify

**Implementation**:
- Every AWS service uses dedicated IAM roles with least-privilege policies
- No long-lived access keys (IAM roles provide temporary credentials)
- VPC endpoints require IAM authentication even from within VPC
- CloudTrail logs every API call for verification

**Code Examples**:
- `40-bedrock.tf`: IAM role with scoped permissions to invoke models
- `41-sagemaker.tf`: IAM role with access only to specific S3 prefixes
- `50-security.tf`: CloudTrail logs all management and data events

### 2. Assume Breach

**Implementation**:
- Separate KMS keys per service (blast radius containment)
- VPC Flow Logs capture all network traffic
- GuardDuty analyzes logs for threats
- Security groups deny all by default

**Code Examples**:
- `20-kms.tf`: 6 separate KMS keys (S3, DynamoDB, OpenSearch, Bedrock, SageMaker, CloudWatch)
- `10-network.tf`: VPC Flow Logs with CloudWatch integration
- `50-security.tf`: GuardDuty detector enabled

### 3. Verify Explicitly

**Implementation**:
- CloudTrail with log file validation
- Security Hub compliance checks (CIS, AWS Foundational)
- CloudWatch metric filters for unauthorized access
- S3 bucket policies enforce HTTPS and VPC endpoint access

**Code Examples**:
- `50-security.tf`: CloudTrail with `enable_log_file_validation = true`
- `50-security.tf`: Security Hub with CIS benchmark
- `30-storage.tf`: S3 bucket policies with `aws:SecureTransport` condition

### 4. Least Privilege Access

**Implementation**:
- IAM policies scoped to specific resources (ARNs, not wildcards)
- Security groups allow only required ports
- S3 buckets block all public access
- KMS key policies restrict usage to specific services

**Code Examples**:
- `10-network.tf`: VPC Flow Logs IAM policy scoped to specific log group ARNs
- `40-bedrock.tf`: Bedrock IAM role can only invoke models (no admin access)
- `30-storage.tf`: S3 public access block enables all 4 settings

### 5. Segment Securely

**Implementation**:
- Private VPC with no internet gateway or NAT gateway
- All AWS service access via VPC endpoints (PrivateLink)
- Security groups isolate workloads
- Separate subnets for different functions

**Code Examples**:
- `10-network.tf`: VPC with no `aws_internet_gateway` or `aws_nat_gateway`
- `11-vpc-endpoints.tf`: VPC interface endpoints for Bedrock, SageMaker, S3
- `10-network.tf`: Private subnets only (no public subnets)

---

## Explicit Zero Trust Constraints

The VPC in this architecture has **explicit constraints** that enforce Zero Trust:

```hcl
# 10-network.tf

# ✗ No Internet Gateway (no inbound internet)
# Intentionally NOT created

# ✗ No NAT Gateway (no outbound internet)
# Intentionally NOT created

# ✗ No Public Subnets
# All subnets have map_public_ip_on_launch = false

# ✓ Private Endpoints Only
# See 11-vpc-endpoints.tf for VPC interface endpoints
```

All AWS service communication happens via VPC endpoints on AWS's private backbone network.

---

## Security & Compliance Features

### Encryption Everywhere

**At Rest**:
- S3: SSE-KMS with customer-managed keys (separate key per bucket)
- DynamoDB: KMS encryption with customer-managed key
- OpenSearch: KMS encryption for indices
- EBS: KMS encryption for SageMaker notebooks
- CloudWatch Logs: KMS encryption

**In Transit**:
- All S3 access enforces HTTPS via bucket policies (`aws:SecureTransport`)
- VPC endpoints use TLS 1.3 for AWS API calls
- OpenSearch node-to-node encryption enabled

### Audit & Monitoring

**CloudTrail**:
- Multi-region trail capturing all API calls
- Log file validation enabled (tamper detection)
- CloudWatch Logs integration for real-time monitoring
- Data events for S3 and DynamoDB

**CloudWatch Alarms**:
- Unauthorized API calls (threshold: 5 in 5 minutes)
- Root account usage (threshold: any usage)
- Custom metric filters on CloudTrail logs

**Security Hub**:
- CIS AWS Foundations Benchmark v1.4.0
- AWS Foundational Security Best Practices
- Continuous compliance monitoring

**GuardDuty**:
- Threat detection analyzing VPC Flow Logs and CloudTrail
- ML-based anomaly detection

### Data Protection

**S3 Buckets**:
- Versioning enabled (accidental deletion protection)
- Public access blocked (all 4 settings)
- Server-side encryption with KMS (SSE-KMS)
- Bucket policies enforce HTTPS and VPC endpoint access
- Lifecycle policies (training data → Glacier after 90 days)

**DynamoDB Tables**:
- Point-in-time recovery (PITR) enabled (5-minute RPO)
- KMS encryption with customer-managed key
- Continuous backups retained for 35 days

---

## Deployment Instructions

### Prerequisites

1. **AWS Account**: AI Factory workload account created within AWS Organization
2. **Permissions**: Sufficient IAM permissions to create resources (recommend AdministratorAccess for initial deployment)
3. **Terraform**: Version 1.9.0 or later
4. **AWS CLI**: Version 2.31 or later (configured with credentials)

### Optional (for full diagram implementation)

1. **AWS Organizations**: Pre-configured at organization level
2. **IAM Identity Center**: Enabled and configured for SSO
3. **Service Control Policies**: Applied to organization or OU
4. **Security Account**: Separate account for aggregated security monitoring

### Step-by-Step Deployment

```bash
# 1. Clone repository
git clone <repository-url>
cd aws-ai-factory

# 2. Configure variables
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your settings

# 3. Initialize Terraform
terraform init

# 4. Review plan
terraform plan

# 5. Deploy infrastructure (takes ~15-20 minutes)
terraform apply

# 6. Verify security controls
terraform output security_summary
```

### Post-Deployment Configuration

**Security Hub**:
1. Review initial compliance findings
2. Suppress false positives if needed
3. Configure SNS notifications for critical findings

**CloudTrail**:
1. Verify logs are flowing to S3 and CloudWatch
2. Test CloudWatch metric alarms

**GuardDuty**:
1. Review initial findings
2. Configure SNS notifications for high-severity findings

**VPC Endpoints**:
1. Test Bedrock API access via endpoint
2. Test SageMaker API access via endpoint
3. Verify S3 access via gateway endpoint

---

## Cost Estimation

### Monthly Cost Breakdown

**Network & Security** ($150-250/month):
- VPC Endpoints: $21/month (3 interface endpoints × $7)
- VPC Flow Logs: $50/month (CloudWatch Logs ingestion)
- CloudTrail: $50/month (management + data events)
- GuardDuty: $30/month (VPC Flow Logs + CloudTrail analysis)

**Encryption & Key Management** ($6-10/month):
- KMS Keys: $6/month (6 keys × $1)
- KMS API Calls: $4/month (estimated)

**Data Storage** ($100-500/month):
- S3 Standard: $0.023/GB/month
- DynamoDB On-Demand: Pay per request
- S3 Lifecycle to Glacier: -80% after 90 days

**AI/ML Compute** ($500-5,000+/month):
- Bedrock: $0.008/1K tokens (Claude 3 Haiku)
- SageMaker: $0.065-$4.00/hour (instance-dependent)
- OpenSearch: $242/month (3-node t3.small cluster)

**Total**: ~$760-$5,770/month (excluding AI inference volume)

### Cost Optimization

1. **Right-size OpenSearch**: Start with t3.small (3 nodes) = $242/month
2. **S3 Intelligent-Tiering**: Automatic tier transitions
3. **DynamoDB On-Demand**: No capacity planning, pay per request
4. **SageMaker Spot**: 70% discount for training jobs
5. **Lifecycle Policies**: Move to Glacier after 90 days, delete after 2 years

---

## Testing & Validation

### Security Validation

```bash
# Run tfsec (static analysis)
tfsec .

# Run checkov (policy as code)
checkov -d .

# Validate Terraform
terraform validate

# Check for drift
terraform plan
```

### Zero Trust Validation

**Test 1: No Internet Access**
```bash
# SSH into SageMaker notebook or use Session Manager
curl https://example.com --max-time 5
# Expected: Operation timed out (no NAT gateway)
```

**Test 2: Private S3 Access**
```bash
# From within VPC (SageMaker notebook)
aws s3 ls s3://ai-factory-training-data-xxx
# Expected: Success (via S3 gateway endpoint)

# From outside VPC (your local machine)
aws s3 ls s3://ai-factory-training-data-xxx --region us-east-1
# Expected: Access Denied (bucket policy enforces VPC endpoint)
```

**Test 3: Encryption at Rest**
```bash
# Check S3 bucket encryption
aws s3api get-bucket-encryption --bucket ai-factory-training-data-xxx
# Expected: SSE-KMS with customer-managed key

# Check DynamoDB encryption
aws dynamodb describe-table --table-name ai-factory-ai-metadata
# Expected: KMS encryption enabled
```

---

## Compliance & Audit

### Supported Standards

- **CIS AWS Foundations Benchmark v1.4.0**
- **AWS Foundational Security Best Practices**
- **NIST Cybersecurity Framework**
- **HIPAA** (with BAA and additional configurations)
- **PCI-DSS** (with additional network segmentation)

### Audit Artifacts

For compliance reviews, export:
1. CloudTrail logs (S3 bucket: `ai-factory-logs-*`)
2. Security Hub findings (JSON export)
3. VPC Flow Logs (CloudWatch Logs)
4. Terraform state (infrastructure as code documentation)

---

## Documentation

- [ZERO_TRUST_ARCHITECTURE.md](ZERO_TRUST_ARCHITECTURE.md) - Comprehensive architecture guide (30+ pages)
- [DIAGRAM_GUIDE.md](DIAGRAM_GUIDE.md) - How to read and present the diagram
- [SECURITY_SCORECARD.md](SECURITY_SCORECARD.md) - Security validation results
- [ARCHITECTURE_LAYERS.md](ARCHITECTURE_LAYERS.md) - 5-layer architecture deep dive
- [DIRECTORY_STRUCTURE.md](DIRECTORY_STRUCTURE.md) - Terraform code organization

---

## Frequently Asked Questions

### Q: Why isn't AWS Organizations in the Terraform code?

**A**: AWS Organizations is an organization-level service that spans all accounts. It's typically managed by a central platform team, not individual workload teams. This Terraform code provisions a single AI Factory workload account that runs within an organization governed by AWS Organizations, IAM Identity Center, and SCPs.

### Q: Can I deploy this without AWS Organizations?

**A**: Yes. The core Zero Trust AI Factory (VPC, endpoints, AI services, security) works in any AWS account. You'll just be missing the organization-level governance shown at the top of the diagram.

### Q: Why is GuardDuty in `30-storage.tf` instead of `50-security.tf`?

**A**: Historical artifact from development. GuardDuty should logically be in `50-security.tf` with other security services. Consider moving it during refactoring.

### Q: How do I enable the full three-plane architecture?

**A**:
1. Set up AWS Organizations (one-time, organization-wide)
2. Enable IAM Identity Center (one-time, organization-wide)
3. Apply Service Control Policies at the organization or OU level
4. Deploy this Terraform code into a member account
5. Configure Security Hub aggregation to a dedicated Security Account

---

**Document Version**: 1.0
**Last Updated**: 2024-02-08
**Terraform Version**: 1.13.4
**AWS Provider**: 6.31.0
**Architecture Status**: Production-Ready ✓
