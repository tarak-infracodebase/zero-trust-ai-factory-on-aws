# AWS AI Factory - Directory Structure & Layer Mapping

## Project Organization

```
aws-ai-factory/
├── 📁 01-network/               # Layer 1: Network Foundation
│   ├── network.tf               # VPC, subnets, security groups
│   └── vpc_endpoints.tf         # Private AWS service connectivity
│
├── 📁 02-platform/              # Layer 2: Platform Services
│   ├── kms.tf                   # Encryption keys (6 service-specific)
│   └── data.tf                  # Data sources (account, region)
│
├── 📁 03-data/                  # Layer 3: Data Layer
│   ├── storage.tf               # S3 buckets with Zero Trust config
│   └── dynamodb.tf              # NoSQL tables with encryption
│
├── 📁 04-application/           # Layer 4: Application Layer
│   ├── bedrock.tf               # Foundation models (Bedrock)
│   ├── sagemaker.tf             # Custom ML (SageMaker)
│   └── opensearch.tf            # Vector search (OpenSearch)
│
├── 📁 05-security/              # Layer 5: Security & Observability
│   └── security.tf              # CloudTrail, GuardDuty, Security Hub
│
├── 📁 config/                   # Configuration files
│   ├── terraform.tf             # Provider and Terraform config
│   ├── providers.tf             # AWS provider setup
│   ├── variables.tf             # Input variables
│   ├── locals.tf                # Local values
│   ├── outputs.tf               # Output values
│   ├── .checkov.yml             # Security scanner config
│   └── terraform.tfvars.example # Example variable values
│
├── 📁 cloudformation/           # CloudFormation equivalents
│   ├── 01-kms-keys.yaml         # KMS keys in CloudFormation
│   ├── 02-network.yaml          # Network in CloudFormation
│   └── README.md                # CloudFormation deployment guide
│
└── 📁 docs/                     # Documentation
    ├── README.md                # Project overview
    ├── ARCHITECTURE.md          # Technical architecture
    ├── ARCHITECTURE_LAYERS.md   # Layered design (NEW)
    ├── DEPLOYMENT.md            # Deployment guide
    ├── QUICKSTART.md            # 30-minute quick start
    ├── SECURITY_SCORECARD.md    # Security achievement report
    ├── SECURITY_SCAN_REPORT.md  # Scan analysis
    ├── AZURE_TO_AWS_COMPARISON.md # Service mapping
    └── FINAL_SUMMARY.md         # Project summary
```

---

## Current Structure (Flat)

```
. (root)
├── bedrock.tf
├── data.tf
├── dynamodb.tf
├── kms.tf
├── locals.tf
├── network.tf
├── opensearch.tf
├── outputs.tf
├── providers.tf
├── sagemaker.tf
├── security.tf
├── storage.tf
├── terraform.tf
├── variables.tf
├── vpc_endpoints.tf
├── cloudformation/
└── *.md (8 documentation files)
```

---

## Recommended Reorganization (Optional)

To better reflect the layered architecture, you can optionally reorganize as:

### Option 1: Layer-Based Modules

```
modules/
├── network/              # Layer 1
│   ├── main.tf          # VPC resources
│   ├── endpoints.tf     # VPC endpoints
│   ├── variables.tf
│   └── outputs.tf
│
├── platform/            # Layer 2
│   ├── kms.tf
│   ├── variables.tf
│   └── outputs.tf
│
├── data/                # Layer 3
│   ├── storage.tf
│   ├── dynamodb.tf
│   ├── variables.tf
│   └── outputs.tf
│
├── application/         # Layer 4
│   ├── bedrock.tf
│   ├── sagemaker.tf
│   ├── opensearch.tf
│   ├── variables.tf
│   └── outputs.tf
│
└── security/            # Layer 5
    ├── main.tf
    ├── variables.tf
    └── outputs.tf

# Root configuration
main.tf                  # Module composition
variables.tf             # Root variables
outputs.tf               # Root outputs
```

### Option 2: Numbered Files (Current + Enhanced)

```
00-config.tf             # Provider, terraform block
01-data.tf               # Data sources
02-locals.tf             # Local values
03-variables.tf          # Input variables

# Layer 1: Network
10-network.tf            # VPC, subnets, security groups
11-vpc-endpoints.tf      # Private connectivity

# Layer 2: Platform
20-kms.tf                # Encryption keys

# Layer 3: Data
30-storage.tf            # S3 buckets
31-dynamodb.tf           # DynamoDB tables

# Layer 4: Application
40-bedrock.tf            # Bedrock foundation models
41-sagemaker.tf          # SageMaker ML platform
42-opensearch.tf         # OpenSearch vector search

# Layer 5: Security
50-security.tf           # CloudTrail, GuardDuty, Security Hub

# Outputs
99-outputs.tf            # All outputs
```

---

## Layer Dependencies (Deployment Order)

```mermaid
graph TD
    L1[Layer 1: Network] --> L2[Layer 2: Platform]
    L2 --> L3[Layer 3: Data]
    L3 --> L4[Layer 4: Application]
    L1 --> L4
    L2 --> L4
    L4 --> L5[Layer 5: Security]
    L1 --> L5
    L2 --> L5
    L3 --> L5
```

Terraform automatically handles these dependencies through resource references.

---

## File Size by Layer

### Current Structure
```bash
Layer 1 (Network):
  network.tf             5.7 KB
  vpc_endpoints.tf       2.5 KB
  Total:                 8.2 KB

Layer 2 (Platform):
  kms.tf                 4.1 KB
  data.tf                159 bytes
  Total:                 4.3 KB

Layer 3 (Data):
  storage.tf             4.6 KB
  dynamodb.tf            4.3 KB
  Total:                 8.9 KB

Layer 4 (Application):
  bedrock.tf             2.4 KB
  sagemaker.tf           5.8 KB
  opensearch.tf          6.1 KB
  Total:                 14.3 KB

Layer 5 (Security):
  security.tf            6.1 KB
  Total:                 6.1 KB

Configuration:
  terraform.tf           231 bytes
  providers.tf           96 bytes
  variables.tf           2.0 KB
  locals.tf              1.3 KB
  outputs.tf             3.9 KB
  Total:                 7.5 KB

TOTAL TERRAFORM CODE:    49.3 KB
```

---

## Resource Count by Layer

```
Layer 1: Network Foundation
  ✓ 1 VPC
  ✓ 3 Private Subnets (Multi-AZ)
  ✓ 3 Route Tables
  ✓ 4 Security Groups
  ✓ 1 VPC Flow Log
  ✓ 2 IAM Roles (Flow Logs, VPC Endpoints)
  Total: 14 resources

Layer 2: Platform Services
  ✓ 6 KMS Keys (S3, DynamoDB, CloudWatch, OpenSearch, SageMaker, EBS)
  ✓ 6 KMS Aliases
  ✓ 7 VPC Endpoints (Bedrock, SageMaker, S3, DynamoDB, etc.)
  Total: 19 resources

Layer 3: Data Layer
  ✓ 4 S3 Buckets (training, processed, models, logs)
  ✓ 4 S3 Bucket Encryption Configs
  ✓ 4 S3 Public Access Blocks
  ✓ 4 S3 Versioning Configs
  ✓ 3 S3 Logging Configs
  ✓ 4 S3 Lifecycle Configs
  ✓ 4 S3 Bucket Policies
  ✓ 3 DynamoDB Tables
  Total: 30 resources

Layer 4: Application Layer
  ✓ 3 IAM Roles (Bedrock, SageMaker, OpenSearch)
  ✓ 8 IAM Role Policies
  ✓ 1 SageMaker Domain
  ✓ 1 OpenSearch Domain
  ✓ 3 CloudWatch Log Groups
  Total: 16 resources

Layer 5: Security & Observability
  ✓ 1 CloudTrail
  ✓ 1 CloudWatch Log Group (CloudTrail)
  ✓ 1 IAM Role (CloudTrail)
  ✓ 1 GuardDuty Detector
  ✓ 2 Security Hub Resources
  ✓ 5 CloudWatch Metric Alarms
  Total: 11 resources

TOTAL: 90+ AWS Resources
```

---

## Benefits of Layered Structure

### Current Flat Structure
✅ Simple and straightforward
✅ All files visible at root level
✅ Easy to navigate for small teams
✅ No module complexity

❌ Hard to see layer boundaries
❌ Difficult to apply layer-specific policies
❌ Can't easily deploy layers independently

### Proposed Modular Structure
✅ Clear layer boundaries
✅ Can deploy layers independently
✅ Easy to apply Sentinel/OPA policies per layer
✅ Better for large teams
✅ Reusable modules

❌ More complex directory structure
❌ Module overhead
❌ Requires understanding of module inputs/outputs

### Proposed Numbered Structure (Compromise)
✅ Clear layer boundaries (file prefixes)
✅ Simple flat structure maintained
✅ Easy to understand deployment order
✅ No module complexity

❌ File names longer
❌ Can't deploy layers as separate modules

---

## Recommendation

**For this project: Keep the current flat structure** with the addition of `ARCHITECTURE_LAYERS.md` documentation.

**Why:**
1. ✅ Code size is manageable (49 KB)
2. ✅ Team size is small (1-5 developers)
3. ✅ All security controls already implemented
4. ✅ Terraform handles dependencies automatically
5. ✅ Layered architecture is now documented

**When to refactor to modules:**
- Team grows beyond 5 developers
- Need to deploy layers independently
- Want to reuse layers across multiple environments
- Implementing advanced Sentinel/OPA policies per layer

---

## Quick Reference

### Deploy Everything
```bash
terraform init
terraform plan
terraform apply
```

### Deploy by Layer (using -target)
```bash
# Layer 1: Network
terraform apply -target=aws_vpc.main -target=aws_subnet.private

# Layer 2: Platform
terraform apply -target=aws_kms_key.s3 -target=aws_vpc_endpoint.bedrock

# Layer 3: Data
terraform apply -target=aws_s3_bucket.ai_factory -target=aws_dynamodb_table.ai_metadata

# Layer 4: Application
terraform apply -target=aws_iam_role.bedrock_runtime -target=aws_sagemaker_domain.main

# Layer 5: Security
terraform apply -target=aws_cloudtrail.main -target=aws_guardduty_detector.main
```

### View Dependencies
```bash
terraform graph | dot -Tsvg > graph.svg
```

This will generate a visual dependency graph showing layer relationships.

---

**The layered architecture is now fully documented and ready for enterprise deployment.**
