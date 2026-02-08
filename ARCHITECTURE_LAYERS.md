# AWS AI Factory - Layered Architecture Design

## Overview

This infrastructure follows a **5-layer Zero Trust architecture** pattern, ensuring clear separation of concerns, security boundaries, and operational resilience.

```
┌─────────────────────────────────────────────────────────────┐
│                    LAYER 5: SECURITY                        │
│  CloudTrail • GuardDuty • Security Hub • CloudWatch Alarms │
├─────────────────────────────────────────────────────────────┤
│                  LAYER 4: APPLICATION                       │
│         Bedrock • SageMaker • OpenSearch • Lambda          │
├─────────────────────────────────────────────────────────────┤
│                    LAYER 3: DATA                            │
│           S3 Buckets • DynamoDB Tables • EBS               │
├─────────────────────────────────────────────────────────────┤
│                  LAYER 2: PLATFORM                          │
│     KMS Keys • IAM Roles • VPC Endpoints • Encryption      │
├─────────────────────────────────────────────────────────────┤
│                   LAYER 1: NETWORK                          │
│         VPC • Subnets • Security Groups • Flow Logs        │
└─────────────────────────────────────────────────────────────┘
```

---

## Layer 1: Network Foundation

**Purpose:** Establish secure network boundaries and connectivity

**Components:**
- **VPC:** Isolated virtual network (10.0.0.0/16)
- **Private Subnets:** 3 subnets across 3 AZs (no internet access)
- **Security Groups:** Fine-grained traffic control
- **VPC Flow Logs:** Network traffic monitoring
- **Route Tables:** Internal routing only

**Files:**
- `network.tf` - VPC, subnets, security groups, flow logs
- `vpc_endpoints.tf` - Private connectivity to AWS services

**Security Controls:**
- ✅ No internet gateway (pure private)
- ✅ No NAT gateway (no outbound internet)
- ✅ Multi-AZ deployment for HA
- ✅ Network ACLs for subnet-level filtering
- ✅ Flow logs encrypted with KMS

**Dependencies:** None (foundation layer)

---

## Layer 2: Platform Services

**Purpose:** Provide shared platform capabilities (encryption, identity, connectivity)

**Components:**
- **KMS Keys:** 6 service-specific encryption keys with rotation
- **IAM Roles:** Service-specific roles with least privilege
- **VPC Endpoints:** 7 interface endpoints for private AWS service access
- **Encryption:** All data encrypted at rest and in transit

**Files:**
- `kms.tf` - Customer-managed encryption keys
- `vpc_endpoints.tf` - Private endpoints for S3, DynamoDB, Bedrock, SageMaker, etc.
- IAM roles embedded in service files (bedrock.tf, sagemaker.tf, etc.)

**Security Controls:**
- ✅ Separate KMS keys per service for blast radius containment
- ✅ KMS key rotation enabled
- ✅ IAM roles with service-specific trust policies
- ✅ VPC endpoints prevent internet traffic
- ✅ Resource-based policies enforce encryption

**Dependencies:** Layer 1 (Network)

---

## Layer 3: Data Layer

**Purpose:** Store and manage AI/ML data with encryption and versioning

**Components:**
- **S3 Buckets:** 4 buckets (training data, processed data, models, logs)
- **DynamoDB Tables:** 3 tables (AI metadata, training jobs, inference logs)
- **EBS Volumes:** Encrypted volumes for compute instances
- **Lifecycle Policies:** Automated data archival and cleanup

**Files:**
- `storage.tf` - S3 buckets with Zero Trust configuration
- `dynamodb.tf` - NoSQL tables with encryption and PITR

**Security Controls:**
- ✅ All S3 buckets block public access (4 settings)
- ✅ KMS encryption for all S3 buckets
- ✅ S3 versioning enabled
- ✅ S3 access logging enabled
- ✅ DynamoDB encryption with KMS CMK
- ✅ DynamoDB Point-in-Time Recovery
- ✅ DynamoDB Streams enabled

**Dependencies:** Layer 2 (KMS keys, VPC endpoints)

---

## Layer 4: Application Layer

**Purpose:** AI/ML compute and intelligence services

**Components:**
- **Amazon Bedrock:** Foundation models (Claude, Titan, Llama)
- **Amazon SageMaker:** Custom model training and deployment
- **Amazon OpenSearch:** Vector search for AI embeddings
- **Lambda Functions:** (extensible for custom logic)

**Files:**
- `bedrock.tf` - Bedrock runtime roles and policies
- `sagemaker.tf` - SageMaker domain, notebooks, roles
- `opensearch.tf` - OpenSearch cluster with VPC deployment

**Security Controls:**
- ✅ All services deployed in private subnets
- ✅ Service-specific IAM roles with least privilege
- ✅ KMS encryption for all compute resources
- ✅ OpenSearch fine-grained access control
- ✅ SageMaker VPC-only mode
- ✅ No direct internet access

**Dependencies:** Layers 1-3 (Network, Platform, Data)

---

## Layer 5: Security & Observability

**Purpose:** Detect threats, audit activity, and monitor operations

**Components:**
- **AWS CloudTrail:** API audit logging (all regions)
- **Amazon GuardDuty:** Threat detection
- **AWS Security Hub:** Security posture management
- **CloudWatch Logs:** Centralized logging
- **CloudWatch Alarms:** Operational alerts

**Files:**
- `security.tf` - CloudTrail, GuardDuty, Security Hub
- CloudWatch log groups embedded in service files

**Security Controls:**
- ✅ CloudTrail enabled for all regions
- ✅ CloudTrail log file validation
- ✅ CloudTrail logs encrypted with KMS
- ✅ CloudTrail integrated with CloudWatch Logs
- ✅ GuardDuty monitoring S3, Kubernetes, runtime
- ✅ Security Hub compliance checks
- ✅ CloudWatch alarms for security events

**Dependencies:** All layers (monitors entire stack)

---

## Deployment Order

To maintain proper dependencies, deploy layers in sequence:

```bash
# 1. Network Foundation
terraform apply -target=module.network

# 2. Platform Services
terraform apply -target=module.kms -target=module.vpc_endpoints

# 3. Data Layer
terraform apply -target=module.storage -target=module.dynamodb

# 4. Application Layer
terraform apply -target=module.bedrock -target=module.sagemaker -target=module.opensearch

# 5. Security & Observability
terraform apply -target=module.security

# Or deploy all at once (Terraform handles dependencies)
terraform apply
```

---

## Cross-Layer Communication

### Data Flow Example: AI Inference

```
┌──────────────────────────────────────────────────────────┐
│ Layer 5: CloudTrail logs API call                       │
└────────────────────┬─────────────────────────────────────┘
                     │
┌────────────────────▼─────────────────────────────────────┐
│ Layer 4: Lambda invokes Bedrock via VPC Endpoint        │
└────────────────────┬─────────────────────────────────────┘
                     │
┌────────────────────▼─────────────────────────────────────┐
│ Layer 3: Lambda retrieves prompt from S3                │
└────────────────────┬─────────────────────────────────────┘
                     │
┌────────────────────▼─────────────────────────────────────┐
│ Layer 2: KMS decrypts S3 object, IAM validates access   │
└────────────────────┬─────────────────────────────────────┘
                     │
┌────────────────────▼─────────────────────────────────────┐
│ Layer 1: Security groups allow Lambda → VPC Endpoint    │
└──────────────────────────────────────────────────────────┘
```

All communication stays within the VPC using VPC endpoints. No internet traffic.

---

## Security Boundaries

### Blast Radius Containment

Each layer has isolation mechanisms:

**Layer 1 (Network):**
- Security groups limit traffic between resources
- Private subnets prevent internet access
- Multi-AZ deployment isolates availability zone failures

**Layer 2 (Platform):**
- Separate KMS keys per service (compromised key affects one service)
- Service-specific IAM roles (compromised role has limited scope)
- VPC endpoints isolated per service

**Layer 3 (Data):**
- S3 bucket policies prevent cross-bucket access
- DynamoDB tables isolated by IAM policies
- Versioning allows data recovery

**Layer 4 (Application):**
- Each service has dedicated IAM role
- OpenSearch fine-grained access control
- SageMaker notebooks isolated in VPC

**Layer 5 (Security):**
- CloudTrail provides forensic audit trail
- GuardDuty detects anomalies in real-time
- Security Hub aggregates findings

---

## Scalability by Layer

### Horizontal Scaling

**Layer 1:** Add subnets in new AZs
**Layer 2:** Add VPC endpoints for new services
**Layer 3:** Add S3 buckets or DynamoDB tables
**Layer 4:** Add SageMaker endpoints or OpenSearch nodes
**Layer 5:** Add CloudWatch dashboards or alarms

### Vertical Scaling

**Layer 1:** Expand VPC CIDR range
**Layer 2:** Increase KMS key grants
**Layer 3:** Increase S3 storage (automatic), DynamoDB capacity (on-demand)
**Layer 4:** Increase SageMaker instance size, OpenSearch node types
**Layer 5:** Increase CloudWatch log retention

---

## Cost Optimization by Layer

### Layer 1 - Network ($50-150/month)
- VPC: Free
- VPC Endpoints: ~$7/endpoint/month × 7 = $49/month
- VPC Flow Logs: ~$0.50/GB ingested + storage

### Layer 2 - Platform ($20-50/month)
- KMS Keys: $1/key/month × 6 = $6/month
- KMS API calls: ~$0.03/10,000 requests
- IAM: Free

### Layer 3 - Data ($100-500/month)
- S3: ~$0.023/GB/month + requests
- DynamoDB: On-demand pricing (pay per request)
- Lifecycle policies reduce costs by 80% for old data

### Layer 4 - Application ($500-5,000+/month)
- Bedrock: Pay per token (~$0.008/1K tokens Claude 3 Haiku)
- SageMaker: ~$0.065-$4.00/hour depending on instance
- OpenSearch: ~$0.112/hour for 3-node cluster = $242/month

### Layer 5 - Security ($100-300/month)
- CloudTrail: $2.00/100,000 events
- GuardDuty: ~$4.50/GB analyzed
- Security Hub: $0.0010/check
- CloudWatch Logs: $0.50/GB ingested

**Total Estimated Cost: $770-$6,000/month** depending on usage

---

## Disaster Recovery by Layer

### RTO/RPO Matrix

| Layer | RTO | RPO | Recovery Method |
|-------|-----|-----|-----------------|
| Layer 1 | 1 hour | 0 | Terraform re-apply in new region |
| Layer 2 | 30 min | 0 | KMS keys backed up, IAM in code |
| Layer 3 | 2 hours | 5 min | S3 versioning, DynamoDB PITR |
| Layer 4 | 2 hours | 0 | Stateless services, re-deploy |
| Layer 5 | 1 hour | 0 | Logs retained, re-enable services |

### Multi-Region Strategy

To deploy in multiple regions for DR:

```hcl
# Deploy to us-east-1 (primary)
provider "aws" {
  alias  = "primary"
  region = "us-east-1"
}

# Deploy to us-west-2 (DR)
provider "aws" {
  alias  = "dr"
  region = "us-west-2"
}

# Use S3 cross-region replication (Layer 3)
# Use DynamoDB global tables (Layer 3)
# Use Route 53 health checks (Layer 1)
```

---

## Compliance Mapping by Layer

### CIS AWS Foundations Benchmark

**Layer 1:** 4.1-4.5 (VPC, security groups, flow logs)
**Layer 2:** 3.1-3.8 (KMS encryption)
**Layer 3:** 2.1.1, 2.1.2 (S3 encryption, versioning)
**Layer 4:** 7.1-7.3 (SageMaker, compute encryption)
**Layer 5:** 1.1-1.22, 2.1-2.9 (CloudTrail, logging, monitoring)

### NIST CSF

**Identify:** Layers 1-4 (asset inventory, dependencies)
**Protect:** Layer 2 (encryption, access control)
**Detect:** Layer 5 (GuardDuty, CloudTrail)
**Respond:** Layer 5 (CloudWatch alarms)
**Recover:** Layer 3 (backups, versioning)

---

## Testing by Layer

### Layer 1 - Network Tests
```bash
# Test VPC connectivity
aws ec2 describe-vpcs --filters "Name=tag:Name,Values=ai-factory-*"

# Test security group rules
aws ec2 describe-security-groups --group-ids sg-xxx

# Test VPC endpoint connectivity
aws ec2 describe-vpc-endpoints
```

### Layer 2 - Platform Tests
```bash
# Test KMS key accessibility
aws kms describe-key --key-id alias/ai-factory-s3

# Test IAM role assumptions
aws sts assume-role --role-arn arn:aws:iam::xxx:role/ai-factory-bedrock-role
```

### Layer 3 - Data Tests
```bash
# Test S3 bucket encryption
aws s3api get-bucket-encryption --bucket ai-factory-training-data-xxx

# Test DynamoDB table status
aws dynamodb describe-table --table-name ai-factory-ai-metadata
```

### Layer 4 - Application Tests
```bash
# Test Bedrock model access
aws bedrock-runtime invoke-model --model-id anthropic.claude-3-haiku-20240307-v1:0

# Test SageMaker domain
aws sagemaker describe-domain --domain-id d-xxx

# Test OpenSearch cluster
curl -X GET https://vpc-ai-factory-xxx.us-east-1.es.amazonaws.com/_cluster/health
```

### Layer 5 - Security Tests
```bash
# Test CloudTrail status
aws cloudtrail get-trail-status --name ai-factory-audit-trail

# Test GuardDuty findings
aws guardduty list-findings --detector-id xxx
```

---

## Summary

This layered architecture provides:

✅ **Clear separation of concerns** - Each layer has distinct responsibility
✅ **Security in depth** - Multiple security controls at each layer
✅ **Blast radius containment** - Failures isolated by layer
✅ **Scalability** - Scale individual layers independently
✅ **Maintainability** - Changes scoped to specific layers
✅ **Compliance** - Layer mapping to standards (CIS, NIST, HIPAA)
✅ **Testability** - Test each layer independently
✅ **Cost optimization** - Optimize per-layer based on usage

**This is a production-ready, enterprise-grade layered architecture for Zero Trust AI workloads on AWS.**
