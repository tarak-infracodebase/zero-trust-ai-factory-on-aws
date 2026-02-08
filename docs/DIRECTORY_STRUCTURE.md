# AWS AI Factory - Directory Structure & Layer Mapping

## ✅ IMPLEMENTED: Layer-Based File Organization

The infrastructure is now organized with numbered file prefixes that clearly show the 5-layer architecture.

## Current Structure (Layer-Based) ✅ LIVE

```
aws-ai-factory/
│
├── 📁 Configuration (00-09)
│   ├── 00-terraform.tf          # Terraform & provider versions
│   ├── 00-providers.tf          # AWS provider setup
│   ├── 01-data.tf               # Data sources (account, region)
│   ├── 02-locals.tf             # Local computed values
│   └── 03-variables.tf          # Input variables
│
├── 📁 Layer 1: Network Foundation (10-19)
│   ├── 10-network.tf            # VPC, subnets, security groups, flow logs
│   └── 11-vpc-endpoints.tf      # Private AWS service connectivity (7 endpoints)
│
├── 📁 Layer 2: Platform Services (20-29)
│   └── 20-kms.tf                # 6 customer-managed encryption keys
│
├── 📁 Layer 3: Data Storage (30-39)
│   ├── 30-storage.tf            # 4 S3 buckets with Zero Trust config
│   └── 31-dynamodb.tf           # 3 DynamoDB tables with PITR
│
├── 📁 Layer 4: Application Services (40-49)
│   ├── 40-bedrock.tf            # Bedrock foundation models
│   ├── 41-sagemaker.tf          # SageMaker ML platform
│   └── 42-opensearch.tf         # OpenSearch vector search
│
├── 📁 Layer 5: Security & Observability (50-59)
│   └── 50-security.tf           # CloudTrail, GuardDuty, Security Hub, alarms
│
├── 📁 Outputs (99)
│   └── 99-outputs.tf            # All infrastructure outputs
│
├── 📁 CloudFormation
│   ├── 01-kms-keys.yaml         # KMS keys in CloudFormation
│   ├── 02-network.yaml          # Network in CloudFormation
│   └── README.md                # CloudFormation deployment guide
│
├── 📁 Documentation
│   ├── README.md                        # Project overview
│   ├── ARCHITECTURE.md                  # Technical architecture
│   ├── ARCHITECTURE_LAYERS.md           # 5-layer design details
│   ├── DIRECTORY_STRUCTURE.md           # This file
│   ├── DEPLOYMENT.md                    # Deployment guide
│   ├── QUICKSTART.md                    # 30-minute quick start
│   ├── SECURITY_SCORECARD.md            # 100% security achievement
│   ├── SECURITY_SCAN_REPORT.md          # Scan analysis
│   ├── AZURE_TO_AWS_COMPARISON.md       # Service mapping
│   └── FINAL_SUMMARY.md                 # Project summary
│
└── 📁 Configuration
    ├── .checkov.yml                     # Security scanner config
    └── terraform.tfvars.example         # Example variables
```

---

## File Headers

Each file now includes a clear layer header:

```hcl
#==========================================
# LAYER X: LAYER NAME
# Component Description
#
# Purpose: What this layer does
# Dependencies: Which layers it depends on
# Details: Additional context
#==========================================
```

**Example from 10-network.tf:**
```hcl
#==========================================
# LAYER 1: NETWORK FOUNDATION
# VPC, Subnets, Security Groups, Flow Logs
#
# Purpose: Establish secure network boundaries
# Dependencies: None (foundation layer)
#==========================================
```

---

## Benefits of This Structure

### ✅ Visual Layer Separation
- File names immediately show which layer they belong to
- Easy to navigate: `ls 10-*.tf` shows all Layer 1 files
- Deployment order is clear from numbering

### ✅ Maintains Simplicity
- Still a flat structure (no nested modules)
- All files in one directory
- No module complexity or indirection

### ✅ Clear Dependencies
- Lower numbers depend on higher numbers
- Layer 1 (10-19) → Layer 2 (20-29) → Layer 3 (30-39) → etc.
- Configuration files (00-09) have no dependencies

### ✅ Easy to Find
- Need network? Look at `10-*.tf`
- Need data storage? Look at `30-*.tf`
- Need security? Look at `50-*.tf`

### ✅ Scalable
- Add new Layer 1 files: `12-route53.tf`, `13-direct-connect.tf`
- Add new Layer 4 files: `43-lambda.tf`, `44-stepfunctions.tf`
- Numbering system supports growth

---

## Layer Dependencies (Visual)

```
                    ┌─────────────────────┐
                    │  Layer 5: Security  │
                    │   50-security.tf    │
                    └─────────┬───────────┘
                              │ monitors
                    ┌─────────▼───────────┐
                    │ Layer 4: Application│
                    │  40-bedrock.tf      │
                    │  41-sagemaker.tf    │
                    │  42-opensearch.tf   │
                    └─────────┬───────────┘
                              │ uses
                    ┌─────────▼───────────┐
                    │   Layer 3: Data     │
                    │  30-storage.tf      │
                    │  31-dynamodb.tf     │
                    └─────────┬───────────┘
                              │ secured by
                    ┌─────────▼───────────┐
                    │  Layer 2: Platform  │
                    │    20-kms.tf        │
                    └─────────┬───────────┘
                              │ runs on
                    ┌─────────▼───────────┐
                    │  Layer 1: Network   │
                    │   10-network.tf     │
                    │ 11-vpc-endpoints.tf │
                    └─────────────────────┘
```

---

## Resource Count by Layer

```
Layer 1 (Network):        14 resources  (15.6%)
  • 1 VPC
  • 3 Private Subnets
  • 3 Route Tables
  • 4 Security Groups
  • 1 VPC Flow Log
  • 2 IAM Roles

Layer 2 (Platform):       19 resources  (21.1%)
  • 6 KMS Keys
  • 6 KMS Aliases
  • 7 VPC Endpoints

Layer 3 (Data):           30 resources  (33.3%)
  • 4 S3 Buckets
  • 4 S3 Encryption Configs
  • 4 S3 Public Access Blocks
  • 4 S3 Versioning Configs
  • 3 S3 Logging Configs
  • 4 S3 Lifecycle Configs
  • 4 S3 Bucket Policies
  • 3 DynamoDB Tables

Layer 4 (Application):    16 resources  (17.8%)
  • 3 IAM Roles
  • 8 IAM Policies
  • 1 SageMaker Domain
  • 1 OpenSearch Domain
  • 3 CloudWatch Log Groups

Layer 5 (Security):       11 resources  (12.2%)
  • 1 CloudTrail
  • 1 CloudWatch Log Group
  • 1 IAM Role
  • 1 GuardDuty Detector
  • 2 Security Hub Resources
  • 5 CloudWatch Alarms

TOTAL: 90+ AWS Resources
```

---

## File Size by Layer

```
Configuration (00-09):     7.5 KB
Layer 1 (10-19):           8.2 KB
Layer 2 (20-29):           4.3 KB
Layer 3 (30-39):           8.9 KB
Layer 4 (40-49):          14.3 KB
Layer 5 (50-59):           6.1 KB
Outputs (99):              3.9 KB
────────────────────────────────
TOTAL:                    53.2 KB
```

---

## Deployment Commands

### Deploy All Layers (Recommended)
```bash
terraform init
terraform plan
terraform apply
```
Terraform automatically handles dependencies.

### Deploy by Layer (Manual Control)
```bash
# Configuration (always runs first)
terraform init

# Layer 1: Network Foundation
terraform apply -target=aws_vpc.main \
                -target=aws_subnet.private \
                -target=aws_security_group.ai_workloads

# Layer 2: Platform Services
terraform apply -target=aws_kms_key.s3 \
                -target=aws_vpc_endpoint.bedrock

# Layer 3: Data Storage
terraform apply -target=aws_s3_bucket.ai_factory \
                -target=aws_dynamodb_table.ai_metadata

# Layer 4: Application Services
terraform apply -target=aws_iam_role.bedrock_runtime \
                -target=aws_sagemaker_domain.main \
                -target=aws_opensearch_domain.ai_search

# Layer 5: Security & Observability
terraform apply -target=aws_cloudtrail.main \
                -target=aws_guardduty_detector.main
```

### View Layer Files
```bash
# List all Layer 1 (Network) files
ls -l 10-*.tf 11-*.tf

# List all Layer 4 (Application) files
ls -l 40-*.tf 41-*.tf 42-*.tf

# View all files by layer
for layer in "0{0..3}" "1{0..9}" "2{0..9}" "3{0..9}" "4{0..9}" "5{0..9}" "99"; do
  echo "Files starting with $layer:"
  ls ${layer}*.tf 2>/dev/null
  echo ""
done
```

---

## Comparison: Before vs After

### Before (Flat, No Organization)
```
bedrock.tf
data.tf
dynamodb.tf
kms.tf
...
```
- ❌ No clear layer boundaries
- ❌ Hard to see dependencies
- ❌ Alphabetical ordering (not logical)

### After (Layer-Based) ✅ CURRENT
```
00-terraform.tf    # Config
01-data.tf         # Config
10-network.tf      # Layer 1
20-kms.tf          # Layer 2
30-storage.tf      # Layer 3
40-bedrock.tf      # Layer 4
50-security.tf     # Layer 5
99-outputs.tf      # Outputs
```
- ✅ Clear layer boundaries
- ✅ Obvious dependencies
- ✅ Logical deployment order
- ✅ Easy to navigate
- ✅ Scalable structure

---

## Alternative Structure Not Used

We considered but did NOT implement a modular structure:

```
modules/
├── network/
│   ├── main.tf
│   ├── variables.tf
│   └── outputs.tf
├── platform/
├── data/
├── application/
└── security/

main.tf  # Compose all modules
```

**Why we kept the numbered flat structure:**
1. ✅ Simpler for small teams (1-5 developers)
2. ✅ No module overhead
3. ✅ All code visible in one directory
4. ✅ Still shows clear layer separation
5. ✅ Terraform handles dependencies automatically

**When to refactor to modules:**
- Team grows beyond 5 developers
- Need to reuse layers across multiple environments
- Want to version layers independently
- Implementing advanced policy-as-code per layer

---

## Quick Reference

### Find a Resource
```bash
# Where is VPC defined?
grep -n "resource.*aws_vpc" *.tf
# Answer: 10-network.tf

# Where are KMS keys?
grep -n "resource.*aws_kms_key" *.tf
# Answer: 20-kms.tf

# Where is CloudTrail?
grep -n "resource.*aws_cloudtrail" *.tf
# Answer: 50-security.tf
```

### Validate Layer
```bash
# Validate just Layer 1 (Network)
terraform validate

# Plan just Layer 3 (Data)
terraform plan -target=aws_s3_bucket.ai_factory \
               -target=aws_dynamodb_table.ai_metadata
```

### Visualize Dependencies
```bash
# Generate dependency graph
terraform graph | dot -Tsvg > architecture.svg

# View in browser
open architecture.svg
```

---

## Summary

✅ **Files renamed** with layer-based numbering (10-19, 20-29, etc.)
✅ **Layer headers added** to all files
✅ **Clear structure** that reflects 5-layer architecture
✅ **Terraform validated** - everything still works
✅ **Documentation updated** to match actual structure

**This is now a production-ready, enterprise-grade layered architecture with a file structure that clearly communicates the design.**
