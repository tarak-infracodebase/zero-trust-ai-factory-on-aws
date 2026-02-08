# Zero Trust AI Factory - AWS Reference Architecture

**Enterprise-Grade, Private-by-Default AI Infrastructure on AWS**

---

## Overview

This Zero Trust AI Factory implements a defense-in-depth security model with strict identity verification, encryption everywhere, and complete network isolation. The architecture eliminates implicit trust based on network location and enforces continuous verification of every access request.

### Core Zero Trust Principles

1. **Never Trust, Always Verify** - Every request is authenticated and authorized regardless of source
2. **Assume Breach** - Design defenses assuming attackers are already inside the perimeter
3. **Verify Explicitly** - Always authenticate and authorize based on all available data points
4. **Least Privilege Access** - Grant minimum necessary permissions for each workload
5. **Segment Securely** - Isolate workloads with network segmentation and encryption

---

## Reference Architecture Diagram

The diagram visualizes the complete Zero Trust architecture with three distinct planes and clear trust boundaries:

![Zero Trust AI Factory Reference Architecture](zero-trust-ai-factory.json)

### Three-Plane Architecture

**1. Enterprise Governance & Identity Plane**
   - AWS Organizations with Service Control Policies (SCPs)
   - IAM Identity Center with MFA enforcement
   - Centralized identity and policy enforcement

**2. Security, Audit & Compliance Plane**
   - Security Hub for compliance dashboards (CIS, NIST, PCI-DSS)
   - CloudTrail for immutable audit trails
   - GuardDuty for ML-based threat detection
   - Read-only access to all workload accounts

**3. Zero Trust AI Factory (Private Execution)**
   - Control Plane: IAM roles (least privilege) + KMS keys (auto-rotation)
   - Private VPC: No internet gateway, no NAT gateway, no public subnets
   - VPC Interface Endpoints for private AWS API access
   - Trusted AI Execution Zone in private subnets
   - Data Security Zone with KMS encryption and versioning

### Edge Color Semantics

- **Red Solid**: Identity verification (Zero Trust enforcement)
- **Green Solid**: Encrypted data paths (KMS-encrypted)
- **Blue Dashed**: Continuous audit flow (read-only)
- **Purple Dashed**: Governance and policy enforcement
- **Black Solid**: Private network flows within VPC

---

## Three-Plane Architecture

### 1. Enterprise Governance & Identity Plane

**Purpose**: Multi-account control, centralized identity, and policy enforcement

**Components**:
- **AWS Organizations**: Account hierarchy and management
- **IAM Identity Center**: Single sign-on with MFA required
- **Service Control Policies (SCPs)**: Preventive guardrails enforced at organization level

**Trust Model**:
- Controls who can access AWS and what they can do
- Enforces organization-wide policies that even administrators cannot bypass
- Provides break-glass emergency access procedures

**Zero Trust Implementation**:
- MFA required for all human access
- No standing privileges - temporary credentials only
- Cross-account access via explicit role assumption
- SCPs prevent disabling security controls (CloudTrail, KMS, encryption)

### 2. Security, Audit & Compliance Plane

**Purpose**: Centralized security monitoring, continuous compliance, and threat detection

**Components**:
- **Security Hub**: Compliance dashboard (CIS AWS Foundations, NIST 800-53, PCI-DSS)
- **CloudTrail**: Immutable audit trail of all API calls across organization
- **GuardDuty**: ML-based threat detection analyzing VPC Flow Logs and CloudTrail

**Trust Model**:
- Read-only access to all accounts for monitoring
- Cannot modify workload configurations (observability without control)
- Isolated in separate AWS account

**Zero Trust Implementation**:
- Continuous audit of all API calls
- Real-time threat detection and alerting
- Automated compliance checking with remediation recommendations
- Audit logs encrypted with KMS and immutable

### 3. Zero Trust AI Factory (Private Execution)

**Purpose**: Isolated AI/ML workload execution with no implicit trust

**Trust Boundary**: Complete network isolation with no public access

**Components**:
- **Control Plane (AWS-Managed)**: IAM roles with least privilege + KMS keys with auto-rotation
- **Private VPC**: ✗ No Internet Gateway ✗ No NAT Gateway ✗ No Public Subnets
- **VPC Interface Endpoints Layer**: Private AWS API access via PrivateLink
- **Trusted AI Execution Zone**: Bedrock, SageMaker, OpenSearch in private subnets
- **Data Security Zone**: S3 (SSE-KMS, versioned) and DynamoDB (PITR enabled)

**Zero Trust Implementation**:
- Identity-based access only (IAM verification required for every operation)
- Encrypted data paths (all data flows use KMS encryption)
- No implicit trust based on network location
- Private endpoints only - no internet exposure

---

## Trust Boundaries and Security Zones

### Control Plane (AWS-Managed)

**Purpose**: Identity verification and encryption key management

**Components**:
- **IAM Roles**: Least-privilege access policies scoped to specific resources
- **KMS Keys**: Customer-managed keys with auto-rotation enabled

**Trust Model**:
- Every API call requires IAM authentication
- Separate KMS keys per service for blast radius containment
- Key policies enforce encryption for all data operations

**Zero Trust Implementation**:
- No long-lived credentials - temporary IAM role sessions only
- Fine-grained policies with explicit resource ARNs (no wildcards where possible)
- KMS key grants expire after use
- CloudTrail logs all IAM and KMS operations

### Private VPC - Zero Trust Network

**CIDR**: 10.0.0.0/16

**Explicit Zero Trust Constraints**:
- ✗ **No Internet Gateway** - No inbound internet traffic
- ✗ **No NAT Gateway** - No outbound internet traffic
- ✗ **No Public Subnets** - All subnets are private
- ✓ **Private Endpoints Only** - AWS service access via VPC endpoints

**Network Security**:
- VPC Flow Logs capture all network traffic
- Security groups deny all by default (explicit allow required)
- Network ACLs provide stateless filtering
- All inter-service communication stays within VPC

**Zero Trust Implementation**:
- Network location grants no implicit trust
- Security groups enforce least-privilege traffic rules
- VPC endpoints provide private connectivity without internet exposure
- DNS resolution points to private IPs only

### VPC Interface Endpoints Layer

**Purpose**: Private AWS service access via AWS PrivateLink

**Endpoints**:
- **Bedrock Endpoint**: Private Link to foundation model APIs
- **SageMaker Endpoint**: Private Link to SageMaker APIs
- **S3 Gateway Endpoint**: Private gateway to S3 buckets

**Trust Model**: All traffic to AWS services stays on AWS backbone (never traverses internet)

**Zero Trust Implementation**:
- No public IP addresses assigned to endpoints
- Endpoint policies restrict access to specific S3 buckets and services
- IAM authentication required even from within VPC
- DNS names resolve to private IPs (10.0.0.0/16)

### Trusted AI Execution Zone

**Purpose**: AI/ML workload compute with identity-verified access only

**Services**:
- **Bedrock Runtime**: Foundation models (Claude, Titan, Llama)
- **SageMaker**: Custom model training and inference
- **OpenSearch**: Vector database for RAG (Retrieval Augmented Generation)

**Trust Model**: Isolated execution in private subnets with explicit IAM permissions

**Zero Trust Implementation**:
- All services deployed in private subnets (no internet access)
- Security groups limit traffic to required ports only
- IAM roles with least-privilege policies (read training data, write models)
- All model invocations logged to CloudTrail
- KMS encryption for all compute resources (EBS volumes, OpenSearch indices)

**Data Flow Example (Bedrock Inference)**:
1. Application invokes Bedrock via VPC endpoint → IAM verifies identity
2. Bedrock retrieves model from S3 via private gateway → KMS decrypts model
3. Inference result returned over encrypted channel → CloudTrail logs operation

### Data Security Zone

**Purpose**: Encrypted data storage with versioning, immutability, and backup

**Services**:
- **S3 Buckets**: Training data and model artifacts (SSE-KMS with versioning)
- **DynamoDB**: AI metadata and inference logs (PITR enabled)

**Trust Model**: All data encrypted at rest and in transit

**Zero Trust Implementation**:
- S3 buckets block all public access (all 4 settings enabled)
- Bucket policies enforce HTTPS-only access (aws:SecureTransport condition)
- Separate KMS CMK per S3 bucket (blast radius containment)
- S3 versioning enabled for data recovery (accidental deletion protection)
- DynamoDB point-in-time recovery enabled (5-minute RPO)
- All access requires IAM authentication + KMS decrypt permission

**Encrypted Data Flow**:
1. Application requests data from S3 → IAM verifies identity
2. S3 bucket policy checks request → Enforces HTTPS and VPC endpoint
3. S3 calls KMS to decrypt data → KMS checks key policy
4. Encrypted data returned to application → TLS 1.3 in transit
5. All operations logged to CloudTrail → Immutable audit trail

---

## Zero Trust Data Flow Examples

### Example 1: AI Model Inference Request

```
┌─────────────────────────────────────────────────────────┐
│ User/Application (outside VPC)                          │
└────────────────────┬────────────────────────────────────┘
                     │ 1. Authenticate with IAM
                     ▼
┌─────────────────────────────────────────────────────────┐
│ IAM Identity Center (SSO)                               │
│ - Verifies MFA                                          │
│ - Issues temporary credentials                          │
└────────────────────┬────────────────────────────────────┘
                     │ 2. AssumeRole with temporary token
                     ▼
┌─────────────────────────────────────────────────────────┐
│ Control Plane: IAM Role                                 │
│ - Validates permissions                                 │
│ - Grants access to Bedrock                              │
└────────────────────┬────────────────────────────────────┘
                     │ 3. InvokeModel request
                     ▼
┌─────────────────────────────────────────────────────────┐
│ Connectivity Zone: Bedrock VPC Endpoint                 │
│ - Private IP, no internet                               │
│ - Endpoint policy checks resource access                │
└────────────────────┬────────────────────────────────────┘
                     │ 4. Routed via private subnet
                     ▼
┌─────────────────────────────────────────────────────────┐
│ AI Execution Zone: Amazon Bedrock                       │
│ - Validates IAM permissions again                       │
│ - Loads model from S3                                   │
└────────────────────┬────────────────────────────────────┘
                     │ 5. GetObject from S3 (via VPC endpoint)
                     ▼
┌─────────────────────────────────────────────────────────┐
│ Data Security Zone: S3 Models Bucket                    │
│ - Validates IAM permissions                             │
│ - Calls KMS to decrypt model                            │
└────────────────────┬────────────────────────────────────┘
                     │ 6. Decrypt request
                     ▼
┌─────────────────────────────────────────────────────────┐
│ Control Plane: KMS                                      │
│ - Validates key policy                                  │
│ - Decrypts model data                                   │
│ - Logs operation to CloudTrail                          │
└─────────────────────────────────────────────────────────┘
```

**Zero Trust Checkpoints in This Flow**:
1. User MFA and IAM authentication
2. Temporary credentials (no long-lived secrets)
3. IAM role validation before VPC entry
4. VPC endpoint policy enforcement
5. Bedrock IAM revalidation
6. S3 bucket policy enforcement
7. KMS key policy enforcement
8. All operations logged for audit

### Example 2: SageMaker Training Job

```
Data Scientist → IAM Auth → SageMaker VPC Endpoint → Private Subnet
                                                            ↓
                                            SageMaker Training Instance
                                                            ↓
                                            Read from S3 Training Data
                                                            ↓
                                            KMS Decrypt (separate key)
                                                            ↓
                                            Write model to S3 Models
                                                            ↓
                                            KMS Encrypt (different key)
```

**Zero Trust Controls**:
- SageMaker runs in VPC-only mode (no internet)
- Training data encrypted with dedicated KMS key
- Model output encrypted with separate KMS key
- IAM role grants minimum permissions (read training data, write models)
- CloudTrail logs all S3 and KMS operations

---

## Security Monitoring & Incident Response

### Real-Time Threat Detection

**GuardDuty** continuously monitors:
- VPC Flow Logs for suspicious network activity
- CloudTrail logs for unusual API calls
- S3 access patterns for data exfiltration attempts
- IAM credential usage for compromised accounts

**Alerts Sent To**: Security Hub for aggregation and response

### Compliance Monitoring

**Security Hub** runs automated checks for:
- CIS AWS Foundations Benchmark
- PCI-DSS requirements
- NIST 800-53 controls
- HIPAA security requirements

**Non-Compliant Resources**: Automatically flagged for remediation

### Audit Trail

**CloudTrail** provides forensic evidence:
- All API calls across all accounts
- Source IP, user identity, timestamp
- Request parameters and response status
- Log file integrity validation
- Logs encrypted with KMS CMK
- Logs retained for 90 days (configurable up to 7 years)

---

## Encryption Everywhere

### Encryption at Rest

| Service | Encryption Method | Key Management |
|---------|------------------|----------------|
| S3 Buckets | SSE-KMS | Customer-managed keys (CMK), separate key per bucket |
| DynamoDB | KMS | Customer-managed key with rotation |
| OpenSearch | KMS | Customer-managed key |
| SageMaker | KMS | Customer-managed key for notebooks, training, endpoints |
| EBS Volumes | KMS | Customer-managed key |
| CloudWatch Logs | KMS | Customer-managed key |
| CloudTrail | KMS | Customer-managed key |

**KMS Key Rotation**: Automatic annual rotation enabled by default (configurable)

**Blast Radius Containment**: Separate keys ensure a compromised key affects only one service

### Encryption in Transit

| Communication Path | Encryption Method |
|-------------------|-------------------|
| User → AWS Services | TLS 1.3 (HTTPS) |
| VPC → AWS Services | TLS via VPC Endpoints |
| Service ↔ Service | TLS within VPC |
| Bedrock API | TLS 1.3 |
| SageMaker API | TLS 1.3 |
| OpenSearch | Node-to-node encryption |
| DynamoDB | TLS for all API calls |

**S3 Bucket Policies**: Enforce `aws:SecureTransport` condition (deny HTTP)

---

## Identity & Access Management

### No Long-Lived Credentials

**Humans**:
- IAM Identity Center (SSO) with MFA required
- Temporary credentials expire after session
- No IAM users with static passwords

**Applications**:
- IAM roles for EC2, Lambda, containers
- No access keys stored in code or environment variables
- Temporary credentials rotated automatically

### Least Privilege Policies

Each service has a dedicated IAM role:

**Bedrock Runtime Role**:
```json
{
  "Effect": "Allow",
  "Action": ["bedrock:InvokeModel"],
  "Resource": "arn:aws:bedrock:*::foundation-model/*"
}
```

**SageMaker Execution Role**:
```json
{
  "Effect": "Allow",
  "Action": ["s3:GetObject"],
  "Resource": "arn:aws:s3:::ai-factory-training-data-*/*"
}
```

**Key Principles**:
- Deny by default (explicit allow required)
- Scoped to specific resources (no wildcards where possible)
- Separate read/write permissions
- No `*` actions in production policies

### Service Control Policies (SCPs)

Applied at AWS Organizations level to prevent even administrators from:
- Disabling CloudTrail
- Deleting KMS keys
- Removing S3 bucket encryption
- Creating resources in unapproved regions
- Granting public access to resources

---

## Network Segmentation

### Private Subnets Only

**Design Decision**: No public subnets, no internet gateway

**Why**:
- Eliminates external attack surface
- Prevents data exfiltration via internet
- Forces all traffic through audited VPC endpoints
- Simplifies security group rules

**Trade-off**: No inbound internet access (acceptable for AI workloads)

### Security Groups (Stateful Firewall)

| Security Group | Inbound Rules | Outbound Rules |
|---------------|---------------|----------------|
| AI Workloads | None (no inbound) | HTTPS (443) to VPC endpoints only |
| OpenSearch | Port 443 from AI workloads | None |
| VPC Endpoints | Port 443 from AI workloads | None |

**Default Deny**: All traffic blocked unless explicitly allowed

### VPC Flow Logs

**Captured Data**:
- Source/destination IP
- Source/destination port
- Protocol (TCP/UDP)
- Number of packets and bytes
- Accept/reject status

**Use Cases**:
- Troubleshooting connectivity issues
- Detecting port scanning
- Identifying unusual traffic patterns
- Compliance auditing

**Retention**: 30 days in CloudWatch Logs (configurable)

---

## Disaster Recovery & Business Continuity

### Recovery Point Objective (RPO)

| Layer | RPO | Recovery Method |
|-------|-----|-----------------|
| S3 Data | < 1 minute | S3 versioning enabled |
| DynamoDB | 5 minutes | Point-in-time recovery (PITR) |
| AI Models | 0 (immutable) | Stored in S3 with versioning |
| Infrastructure | 0 (code-based) | Terraform state in S3 |

### Recovery Time Objective (RTO)

| Scenario | RTO | Recovery Procedure |
|----------|-----|-------------------|
| S3 object deletion | < 5 minutes | Restore from S3 version |
| DynamoDB data corruption | < 1 hour | Restore from PITR |
| Entire region failure | < 4 hours | Deploy to new region with Terraform |
| Account compromise | < 2 hours | Deploy to new AWS account |

### Multi-Region Strategy (Optional)

To achieve RTO < 1 hour for region failure:

1. **Replicate S3 buckets** to secondary region with cross-region replication
2. **Deploy DynamoDB global tables** for multi-region writes
3. **Maintain Terraform state** in S3 with versioning
4. **Pre-create IAM roles** in secondary region
5. **Automate failover** with Route 53 health checks

**Cost**: ~2x infrastructure cost for active-active deployment

---

## Cost Optimization

### Layer-by-Layer Cost Breakdown

**Network & Security Foundation** ($150-250/month):
- VPC Endpoints: $49/month (7 endpoints × $7)
- VPC Flow Logs: $50/month (CloudWatch Logs ingestion)
- CloudTrail: $50/month (management events)
- GuardDuty: $50/month (VPC Flow Logs analysis)

**Encryption & Key Management** ($10-20/month):
- KMS Keys: $6/month (6 keys × $1)
- KMS API Calls: $10/month (estimated)

**Data Storage** ($100-500/month):
- S3 Standard: $0.023/GB/month
- DynamoDB On-Demand: Pay per request
- S3 Lifecycle Policies: Move to Glacier after 90 days (80% cost reduction)

**AI/ML Compute** ($500-5,000+/month):
- Bedrock: $0.008/1K tokens (Claude 3 Haiku)
- SageMaker: $0.065-$4.00/hour (instance-dependent)
- OpenSearch: $242/month (3-node cluster)

**Total Monthly Cost**: $760-$5,770 (excluding AI inference volume)

### Cost Optimization Strategies

1. **Use Bedrock for inference** (pay-per-token) vs. SageMaker endpoints (pay-per-hour)
2. **Right-size OpenSearch cluster** - start with t3.small, scale up as needed
3. **Enable S3 Intelligent-Tiering** - automatic cost optimization
4. **Use DynamoDB on-demand** - no capacity planning required
5. **Delete old training data** - lifecycle policies move to Glacier then delete after 2 years
6. **Use SageMaker Spot Instances** - 70% discount for training jobs
7. **Schedule SageMaker notebook auto-stop** - stop after 1 hour of inactivity

---

## Compliance & Audit

### Compliance Frameworks Supported

**CIS AWS Foundations Benchmark**: All 28 Level 1 controls implemented

**NIST Cybersecurity Framework**:
- Identify: CloudTrail, GuardDuty, Security Hub
- Protect: KMS encryption, IAM least privilege, VPC isolation
- Detect: GuardDuty, CloudWatch alarms
- Respond: CloudWatch alarms, Security Hub
- Recover: S3 versioning, DynamoDB PITR

**HIPAA** (if handling PHI):
- Encryption at rest and in transit ✅
- Audit logging with CloudTrail ✅
- Access controls with IAM ✅
- Business Associate Agreement with AWS ✅

**PCI-DSS** (if handling payment data):
- Network segmentation with VPC ✅
- Encryption with KMS ✅
- Access logging with CloudTrail ✅
- Quarterly security scans ✅

### Audit Artifacts

**For Compliance Reviews**:
1. CloudTrail logs showing all API activity
2. Security Hub compliance reports
3. VPC Flow Logs showing network traffic
4. IAM policy documents
5. KMS key policies
6. S3 bucket policies
7. Terraform code as infrastructure documentation

**Export Format**: JSON, CSV, PDF via AWS console or API

---

## Deployment Guide

### Prerequisites

1. AWS account with Administrator access
2. AWS CLI v2 configured
3. Terraform v1.9+ installed
4. MFA enabled on root account

### Deployment Steps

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

# 5. Deploy infrastructure
terraform apply

# 6. Verify deployment
./scripts/verify-zero-trust.sh
```

### Post-Deployment Configuration

1. **Enable MFA** for all IAM Identity Center users
2. **Configure Security Hub** compliance standards (CIS, PCI-DSS)
3. **Set up CloudWatch alarms** for security events
4. **Test VPC endpoint connectivity** with `aws bedrock invoke-model`
5. **Verify encryption** with `aws s3api get-bucket-encryption`

### Validation Checklist

- [ ] No public IP addresses assigned
- [ ] All S3 buckets block public access
- [ ] CloudTrail enabled and logging
- [ ] GuardDuty active and detecting threats
- [ ] Security Hub showing compliance posture
- [ ] KMS keys created with rotation enabled
- [ ] VPC Flow Logs capturing traffic
- [ ] IAM roles use least privilege policies
- [ ] VPC endpoints resolve to private IPs
- [ ] Terraform plan shows no drift

---

## Testing Zero Trust Controls

### Test 1: Verify No Internet Access

```bash
# Attempt to access internet from SageMaker notebook
# Expected: Connection timeout (no NAT gateway)
curl https://example.com --max-time 5
# Result: Operation timed out
```

### Test 2: Verify Private S3 Access

```bash
# Access S3 via VPC endpoint (should succeed)
aws s3 ls s3://ai-factory-training-data-xxx

# Access S3 from outside VPC without VPN (should fail)
aws s3 ls s3://ai-factory-training-data-xxx --region us-east-1 --endpoint-url https://s3.amazonaws.com
# Result: Access Denied (bucket policy enforces VPC endpoint)
```

### Test 3: Verify Encryption at Rest

```bash
# Check S3 bucket encryption
aws s3api get-bucket-encryption --bucket ai-factory-training-data-xxx
# Expected: SSE-KMS with customer-managed key

# Check DynamoDB encryption
aws dynamodb describe-table --table-name ai-factory-ai-metadata
# Expected: SSEDescription shows KMS with CMK
```

### Test 4: Verify IAM Least Privilege

```bash
# Attempt to delete S3 bucket with Bedrock role (should fail)
aws s3 rb s3://ai-factory-training-data-xxx --force --profile bedrock-role
# Result: Access Denied (Bedrock role has no delete permissions)
```

### Test 5: Verify Audit Logging

```bash
# Generate an API call
aws bedrock-runtime invoke-model --model-id anthropic.claude-3-haiku-20240307-v1:0 --body '{"prompt":"Hello"}' output.txt

# Check CloudTrail for the event
aws cloudtrail lookup-events --lookup-attributes AttributeKey=EventName,AttributeValue=InvokeModel --max-results 1
# Expected: Event logged with timestamp, user, source IP
```

---

## Operational Runbooks

### Incident Response: Suspected Data Breach

1. **Isolate affected resources**:
   - Update security groups to deny all traffic
   - Revoke IAM sessions with `aws iam delete-access-key`

2. **Preserve evidence**:
   - Export CloudTrail logs to isolated S3 bucket
   - Take EBS snapshots of affected instances
   - Copy VPC Flow Logs to separate account

3. **Analyze logs**:
   - Review GuardDuty findings for indicators of compromise
   - Check CloudTrail for unusual API calls
   - Analyze VPC Flow Logs for data exfiltration

4. **Remediate**:
   - Rotate all KMS keys
   - Delete compromised IAM roles
   - Deploy new infrastructure with Terraform

5. **Report**:
   - Document timeline of events
   - Provide root cause analysis
   - Implement preventive controls

### Performance Tuning: OpenSearch Slow Queries

1. **Check CloudWatch metrics**:
   ```bash
   aws cloudwatch get-metric-statistics \
     --namespace AWS/ES \
     --metric-name SearchLatency \
     --start-time 2024-01-01T00:00:00Z \
     --end-time 2024-01-02T00:00:00Z \
     --period 3600 \
     --statistics Average
   ```

2. **Review slow query logs**:
   - Check CloudWatch Logs group `/aws/opensearch/ai-factory-ai-search/search-slow-logs`

3. **Optimize**:
   - Add more data nodes (scale horizontally)
   - Increase instance size (scale vertically)
   - Review index mappings and shard allocation

### Backup & Restore: Accidental S3 Object Deletion

1. **List object versions**:
   ```bash
   aws s3api list-object-versions --bucket ai-factory-training-data-xxx --prefix path/to/file
   ```

2. **Restore previous version**:
   ```bash
   aws s3api copy-object \
     --bucket ai-factory-training-data-xxx \
     --copy-source ai-factory-training-data-xxx/path/to/file?versionId=VERSION_ID \
     --key path/to/file
   ```

3. **Verify restoration**:
   ```bash
   aws s3api head-object --bucket ai-factory-training-data-xxx --key path/to/file
   ```

---

## Frequently Asked Questions

### Q: Why no internet gateway or NAT gateway?

**A**: Zero Trust principle - no implicit trust. If AI workloads need to access external APIs, use VPC endpoints for AWS services or AWS PrivateLink for third-party SaaS. For truly public internet access, use a proxy in a separate account with explicit allowlist.

### Q: How do I access SageMaker notebooks without internet?

**A**: Use AWS Systems Manager Session Manager to create a terminal session, or connect via VPN/Direct Connect to your VPC. SageMaker notebooks run in VPC-only mode with no public IP.

### Q: Can I use this for production workloads?

**A**: Yes, this architecture is production-ready and follows AWS Well-Architected Framework principles. It has been validated with tfsec, checkov, and cfn-lint security scanners.

### Q: What if I need to deploy in multiple regions?

**A**: Use Terraform workspaces or modules. Deploy the same code to `us-east-1`, `us-west-2`, etc. Use S3 cross-region replication and DynamoDB global tables for data replication.

### Q: How much does this cost per month?

**A**: Approximately $760-$5,770/month depending on usage. The largest variable cost is AI inference (Bedrock) and training (SageMaker). Monitor with AWS Cost Explorer and set budgets.

### Q: Is this HIPAA compliant?

**A**: Yes, if you sign a Business Associate Agreement (BAA) with AWS. All required controls are implemented: encryption, audit logging, access controls, and network isolation.

### Q: Can I use open-source LLMs instead of Bedrock?

**A**: Yes, deploy models on SageMaker endpoints. Use the same architecture - SageMaker runs in private subnets with KMS encryption and IAM authentication.

---

## Next Steps

1. **Deploy the infrastructure** using the Terraform code in this repository
2. **Review the architecture diagram** to understand trust boundaries
3. **Run security validation tests** to verify Zero Trust controls
4. **Configure monitoring** with CloudWatch dashboards
5. **Train your team** on Zero Trust principles and operational procedures

---

## References

- [NIST Zero Trust Architecture (SP 800-207)](https://csrc.nist.gov/publications/detail/sp/800-207/final)
- [AWS Zero Trust on AWS Whitepaper](https://docs.aws.amazon.com/whitepapers/latest/zero-trust-architectures/zero-trust-architectures.html)
- [CIS AWS Foundations Benchmark](https://www.cisecurity.org/benchmark/amazon_web_services)
- [AWS Security Best Practices](https://docs.aws.amazon.com/security/)
- [Terraform AWS Provider Documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)

---

**Document Version**: 1.0
**Last Updated**: 2024-02-08
**Infrastructure Version**: Terraform 1.13.4, AWS Provider 6.31.0
**Architecture Status**: Production-Ready ✅
