# Architecture - Zero Trust Enterprise AI Factory on AWS

## Executive Summary

This architecture implements a **Zero Trust AI Factory** on AWS, converting Azure AI Foundry concepts to AWS native services. The design prioritizes security, compliance, and operational excellence from day one.

## Design Principles

### 1. Zero Trust by Default
- No public network access to any service
- Private connectivity via VPC endpoints (AWS PrivateLink)
- Deny-by-default security groups
- Network segmentation by workload type

### 2. Encryption Everywhere
- Customer-managed KMS keys for all services
- Automatic key rotation enabled
- Encryption at rest and in transit (TLS 1.2+)
- Separate keys per service for isolation

### 3. Identity Without Secrets
- IAM roles for service-to-service authentication
- No long-lived credentials stored in code
- Least privilege access policies
- Fine-grained access control

### 4. Observable by Design
- Comprehensive CloudWatch logging
- CloudTrail for full audit trail
- GuardDuty for threat detection
- Security Hub for compliance monitoring
- VPC Flow Logs for network visibility

### 5. Resilient and Scalable
- Multi-AZ deployment for high availability
- Auto-scaling capabilities where applicable
- Point-in-time recovery for databases
- Automated backups and snapshots

## Service Architecture

### Core Components

```
┌─────────────────────────────────────────────────────────────┐
│                        AWS Account                          │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  ┌───────────────────────────────────────────────────┐    │
│  │                     VPC                           │    │
│  │  ┌──────────────────┐  ┌────────────────────┐   │    │
│  │  │ Private Subnets  │  │ Endpoint Subnets   │   │    │
│  │  │                  │  │                    │   │    │
│  │  │  • SageMaker     │  │  • VPC Endpoints   │   │    │
│  │  │  • OpenSearch    │  │    - Bedrock       │   │    │
│  │  │                  │  │    - S3            │   │    │
│  │  │                  │  │    - DynamoDB      │   │    │
│  │  │                  │  │    - KMS           │   │    │
│  │  │                  │  │    - Logs          │   │    │
│  │  └──────────────────┘  └────────────────────┘   │    │
│  └───────────────────────────────────────────────────┘    │
│                                                             │
│  Managed Services (Outside VPC):                           │
│  • S3 Buckets (accessed via VPC endpoint)                  │
│  • DynamoDB Tables (accessed via VPC endpoint)             │
│  • Bedrock (accessed via VPC endpoint)                     │
│  • KMS (accessed via VPC endpoint)                         │
│                                                             │
│  Security & Monitoring:                                     │
│  • CloudTrail → Audit logs                                 │
│  • GuardDuty → Threat detection                            │
│  • Security Hub → Compliance monitoring                    │
│  • CloudWatch → Metrics and logs                           │
└─────────────────────────────────────────────────────────────┘
```

## Azure to AWS Service Mapping

| Azure Service | AWS Service | Purpose | Notes |
|--------------|-------------|---------|-------|
| **AI & ML** |
| Azure AI Foundry | Amazon Bedrock + SageMaker | AI platform | Bedrock for foundation models, SageMaker for custom ML |
| Azure AI Services | Amazon Bedrock | Managed AI models | Claude, Titan, Llama, etc. |
| Azure AI Search | Amazon OpenSearch | Vector search | Supports k-NN for embeddings |
| **Data** |
| Cosmos DB | Amazon DynamoDB | NoSQL database | Pay-per-request billing |
| Azure Storage | Amazon S3 | Object storage | Standard and IA storage classes |
| **Security** |
| Azure Key Vault | AWS KMS + Secrets Manager | Encryption keys | Separate KMS keys per service |
| Managed Identity | IAM Roles | Identity | No credentials in code |
| Private Endpoints | VPC Endpoints (PrivateLink) | Private connectivity | Interface and gateway endpoints |
| NSGs | Security Groups | Network firewall | Stateful firewall rules |
| **Monitoring** |
| Azure Monitor | CloudWatch | Metrics & logs | Centralized logging |
| Log Analytics | CloudWatch Logs Insights | Log queries | SQL-like query language |
| **Security & Compliance** |
| Microsoft Defender | GuardDuty | Threat detection | ML-based anomaly detection |
| Azure Security Center | Security Hub | Compliance | CIS benchmarks, best practices |
| Azure Policy | AWS Config + SCPs | Governance | Policy-as-code |

## Network Architecture

### VPC Design

**CIDR:** 10.0.0.0/16 (65,536 IPs)

**Subnets:**
- **Private Subnets (3 AZs):** 10.0.0.0/20, 10.0.16.0/20, 10.0.32.0/20
  - For AI workloads (SageMaker, OpenSearch)
  - No internet gateway route
  - Access AWS services via VPC endpoints

- **Endpoint Subnets (3 AZs):** 10.0.48.0/20, 10.0.64.0/20, 10.0.80.0/20
  - For VPC endpoints (PrivateLink)
  - Dedicated to private connectivity
  - Isolated from workload subnets

**Security Groups:**

1. **VPC Endpoints SG**
   - Ingress: HTTPS (443) from private subnets only
   - Egress: Deny all (endpoints don't need outbound)

2. **AI Workloads SG**
   - Ingress: Internal communication within SG
   - Egress: HTTPS (443) to VPC endpoints SG
   - Egress: Internal communication within SG

3. **OpenSearch SG**
   - Ingress: HTTPS (443) from AI Workloads SG
   - Ingress: Internal cluster communication
   - Egress: Internal cluster communication

4. **SageMaker SG**
   - Ingress: Internal communication
   - Egress: HTTPS to VPC endpoints and OpenSearch

## Data Architecture

### Storage Layer (S3)

**Buckets:**
1. **ai-models** - ML model artifacts, weights, configs
2. **training-data** - Raw training datasets
3. **processed-data** - Curated, processed datasets
4. **logs** - Centralized logging bucket

**Security:**
- Block all public access (4 settings enabled)
- Server-side encryption with CMK
- Versioning enabled
- HTTPS-only enforced via bucket policy
- Lifecycle policies for cost optimization
- GuardDuty S3 protection enabled

**Lifecycle:**
- Noncurrent versions → Standard-IA after 30 days
- Noncurrent versions → Glacier IR after 90 days
- Noncurrent versions deleted after 365 days
- Abort incomplete multipart uploads after 7 days

### Database Layer (DynamoDB)

**Tables:**

1. **ai-metadata**
   - Purpose: Model metadata, versions, registry
   - Key: ModelId (HASH), Version (RANGE)
   - GSI: StatusIndex (for querying by status)
   - Streams: Enabled for change data capture

2. **training-jobs**
   - Purpose: Training job tracking and history
   - Key: JobId (HASH), Timestamp (RANGE)
   - GSI: StatusIndex (for active job queries)

3. **inference-logs**
   - Purpose: Inference request audit trail
   - Key: RequestId (HASH), Timestamp (RANGE)
   - TTL: Enabled (auto-cleanup old logs)

**Security:**
- Encryption at rest with CMK
- Point-in-time recovery enabled
- Private access via VPC endpoint
- IAM policies for least privilege

**Monitoring:**
- CloudWatch alarms for read/write throttling
- Stream-based triggers for automation

### Vector Search (OpenSearch)

**Configuration:**
- **Version:** OpenSearch 2.11
- **Instances:** 3 × r6g.large.search (dedicated masters)
- **Storage:** 100 GB EBS gp3 per node (300 GB total)
- **Availability:** Multi-AZ with 3 replicas

**Security:**
- VPC-only deployment (no public endpoint)
- Encryption at rest with CMK
- Node-to-node encryption (TLS)
- HTTPS enforced (TLS 1.2+)
- Fine-grained access control (IAM)
- Anonymous auth disabled

**Logging:**
- Audit logs → CloudWatch
- Application logs → CloudWatch
- Index slow logs → CloudWatch

**Use Cases:**
- Semantic search over documents
- k-NN vector search for embeddings
- Full-text search with filters
- Hybrid search (keyword + semantic)

## AI/ML Architecture

### Amazon Bedrock

**Purpose:** Managed foundation models for generative AI

**Models Available:**
- Anthropic Claude (v2, v3 Opus/Sonnet/Haiku)
- Amazon Titan (Text, Embeddings)
- Meta Llama 2/3
- Cohere Command
- AI21 Jurassic
- Stability AI (images)

**Access Pattern:**
- VPC endpoint for private connectivity
- IAM role-based authentication
- Pay-per-token pricing
- No infrastructure to manage

**Integration:**
```python
bedrock = boto3.client('bedrock-runtime')
response = bedrock.invoke_model(
    modelId='anthropic.claude-3-sonnet-20240229-v1:0',
    body=json.dumps(payload)
)
```

### Amazon SageMaker

**Purpose:** Custom ML model training, deployment, and MLOps

**Components:**
- **SageMaker Studio:** Web-based IDE for ML development
- **SageMaker Training:** Managed training jobs
- **SageMaker Endpoints:** Real-time inference
- **SageMaker Pipelines:** MLOps automation

**Deployment:**
- VPC-only (no internet access)
- Notebook output sharing disabled
- IAM role for execution
- Encryption with CMK
- Security group for network isolation

**Workflow:**
1. Develop in SageMaker Studio
2. Train models with SageMaker Training Jobs
3. Store models in S3 (encrypted)
4. Deploy to SageMaker Endpoints
5. Log metadata to DynamoDB

## Encryption Architecture

### KMS Key Strategy

**Separate keys per service domain:**

1. **S3 Key** - For S3 bucket encryption
2. **DynamoDB Key** - For DynamoDB table encryption
3. **CloudWatch Key** - For CloudWatch Logs encryption
4. **Secrets Key** - For Secrets Manager encryption
5. **OpenSearch Key** - For OpenSearch encryption
6. **SageMaker Key** - For SageMaker storage encryption

**Key Management:**
- Automatic rotation enabled (annual)
- 30-day deletion window (recovery period)
- CloudTrail logging of all key usage
- IAM policies for least privilege access

**Key Policies:**
- Root account admin access
- Service-specific encrypt/decrypt permissions
- Audit logging for all operations

## Security & Compliance

### CloudTrail

**Configuration:**
- Multi-region trail
- Management events: All
- Data events: S3 and DynamoDB
- Log file validation enabled
- Encryption with CMK
- Insights enabled for anomaly detection

**Coverage:**
- Every API call logged
- Data access tracked
- Log integrity verified
- Tamper-proof audit trail

### GuardDuty

**Features:**
- S3 protection enabled
- Kubernetes audit log analysis
- VPC Flow Log analysis
- DNS query analysis
- Machine learning for anomaly detection

**Findings:**
- Real-time threat detection
- Severity scoring
- Integration with Security Hub
- SNS notifications for critical findings

### Security Hub

**Standards:**
- CIS AWS Foundations Benchmark v1.4.0
- AWS Foundational Security Best Practices v1.0.0
- Continuous compliance monitoring
- Automated remediation recommendations

**Compliance:**
- 150+ security checks
- Pass/fail scoring
- Trend analysis
- Multi-account aggregation (optional)

### CloudWatch Alarms

**Security Alarms:**
- Unauthorized API calls (threshold: 5 in 5 minutes)
- Root account usage (threshold: any usage)
- DynamoDB read throttling
- DynamoDB write throttling

**Notifications:**
- SNS topic for security alerts
- Email/SMS subscriptions
- Integration with incident response systems

## High Availability & Disaster Recovery

### Multi-AZ Deployment

**Services with Multi-AZ:**
- VPC subnets (3 AZs)
- OpenSearch cluster (3 nodes across AZs)
- VPC endpoints (3 subnets across AZs)
- DynamoDB (automatic replication)
- S3 (automatic replication)

**Availability Targets:**
- OpenSearch: 99.9% SLA (3 replicas)
- DynamoDB: 99.99% SLA
- S3: 99.99% availability
- VPC endpoints: 99.95% SLA

### Backup Strategy

**Automated Backups:**
- DynamoDB: Point-in-time recovery (continuous)
- OpenSearch: Daily snapshots to S3
- S3: Versioning enabled (all changes preserved)

**Retention:**
- DynamoDB: 35 days (AWS default)
- OpenSearch: 14 days automated, custom manual snapshots
- S3 versions: 365 days (configurable lifecycle policy)

### Disaster Recovery

**RTO/RPO Targets:**
- DynamoDB: RTO <1 hour, RPO <5 minutes (PITR)
- OpenSearch: RTO <2 hours, RPO <24 hours (daily snapshots)
- S3: RTO immediate, RPO 0 (versioning)

**Recovery Procedures:**
1. DynamoDB: Restore from point-in-time
2. OpenSearch: Restore from snapshot
3. S3: Restore deleted/modified objects
4. Infrastructure: Re-deploy via Terraform

## Cost Optimization

### Cost Structure

**Fixed Costs (~$565/month):**
- OpenSearch cluster: ~$500
- VPC interface endpoints: ~$50
- KMS keys: ~$6
- CloudTrail: ~$10

**Variable Costs:**
- DynamoDB: Pay-per-request (~$1-10/month for light usage)
- S3 storage: ~$0.023/GB/month
- SageMaker compute: Pay-per-hour (training/inference)
- Bedrock: Pay-per-token
- CloudWatch Logs: ~$0.50/GB ingested
- Data transfer: Minimal (VPC endpoints = no internet egress)

### Cost Optimization Strategies

1. **Use Gateway Endpoints** (S3, DynamoDB)
   - Free, no hourly charges
   - Reduces data transfer costs

2. **S3 Lifecycle Policies**
   - Transition to cheaper storage classes
   - Expire old versions automatically

3. **DynamoDB On-Demand**
   - No minimum capacity
   - No idle costs
   - Auto-scales with traffic

4. **OpenSearch Sizing**
   - Start with r6g (Graviton2) for 20% cost savings
   - Monitor utilization, resize as needed

5. **SageMaker Savings Plans**
   - Up to 64% savings for committed usage
   - Applies to training and inference

6. **CloudWatch Log Retention**
   - Set appropriate retention (30 days default)
   - Export to S3 for long-term storage

## Operational Considerations

### Access Patterns

**How to Access Services:**
1. **SageMaker Studio:** Generate presigned URL via CLI
2. **OpenSearch:** SSM Session Manager port forwarding
3. **S3/DynamoDB:** AWS SDK from within VPC
4. **Bedrock:** AWS SDK via VPC endpoint

**No Direct Internet Access:**
- All services accessed through VPC endpoints
- No bastion host by default
- Use SSM Session Manager for debugging

### Monitoring & Alerting

**CloudWatch Dashboards:**
- SageMaker training job metrics
- Bedrock invocation latency/errors
- OpenSearch cluster health
- DynamoDB capacity metrics
- VPC endpoint metrics

**Log Aggregation:**
- All logs sent to CloudWatch Logs
- Encrypted with KMS
- Queryable via Logs Insights
- Exported to S3 for long-term storage

### Maintenance Windows

**Automated Maintenance:**
- OpenSearch: Weekly maintenance window (configurable)
- DynamoDB: Zero-downtime updates
- S3: No maintenance windows
- VPC endpoints: Managed by AWS

**Manual Updates:**
- Terraform state updates
- KMS key policies
- IAM role permissions
- Security group rules

## Extending the Architecture

### Adding New Services

1. **Add VPC Endpoint:** Create interface endpoint for new service
2. **Update Security Groups:** Allow traffic to new endpoint
3. **Create IAM Roles:** Grant least privilege access
4. **Enable Logging:** Send logs to CloudWatch
5. **Create Alarms:** Monitor service health

### Integrating with CI/CD

```yaml
# Example: GitHub Actions workflow
- name: Deploy SageMaker Model
  run: |
    aws sagemaker create-model \
      --model-name $MODEL_NAME \
      --primary-container Image=$IMAGE_URI \
      --execution-role-arn $ROLE_ARN
```

### Multi-Account Strategy

**Recommended:**
- **Dev Account:** Non-production workloads
- **Prod Account:** Production AI workloads
- **Security Account:** CloudTrail, GuardDuty, Security Hub aggregation
- **Shared Services:** VPN, Direct Connect, DNS

**Cross-Account Access:**
- IAM roles for cross-account access
- S3 bucket policies for data sharing
- VPC peering or Transit Gateway for networking

## Security Best Practices

### Implemented Controls

✅ Network isolation (VPC)
✅ Private connectivity (VPC endpoints)
✅ Encryption at rest (KMS)
✅ Encryption in transit (TLS 1.2+)
✅ No long-lived credentials (IAM roles)
✅ Least privilege access (IAM policies)
✅ Audit logging (CloudTrail)
✅ Threat detection (GuardDuty)
✅ Compliance monitoring (Security Hub)
✅ Network monitoring (VPC Flow Logs)
✅ Block public access (S3, OpenSearch)
✅ Versioning and lifecycle (S3)
✅ Point-in-time recovery (DynamoDB)
✅ Multi-AZ deployment
✅ Automated backups

### Additional Recommendations

🔲 Enable MFA for IAM users
🔲 Implement AWS Organizations SCPs
🔲 Use AWS Config for drift detection
🔲 Enable AWS Macie for data classification
🔲 Implement AWS WAF for API protection
🔲 Use AWS Secrets Manager for application secrets
🔲 Enable AWS Systems Manager Session Manager
🔲 Implement AWS Control Tower for governance

## Compliance Mappings

### CIS AWS Foundations Benchmark

**Implemented Controls:**
- 2.1.1: Ensure CloudTrail is enabled (✓)
- 2.1.2: CloudTrail log file validation (✓)
- 2.3.1: S3 bucket logging enabled (✓)
- 2.3.2: S3 Block Public Access (✓)
- 3.1: VPC Flow Logs enabled (✓)
- 3.8: Encryption at rest (✓)

### AWS Well-Architected Framework

**Pillars Addressed:**

1. **Security:** Zero Trust, encryption, IAM roles
2. **Reliability:** Multi-AZ, backups, monitoring
3. **Performance:** Optimized instance types, caching
4. **Cost Optimization:** Pay-per-use, lifecycle policies
5. **Operational Excellence:** IaC, monitoring, automation

## Conclusion

This Zero Trust AI Factory architecture provides:
- **Security-first design** with no public exposure
- **Production-grade reliability** with Multi-AZ deployment
- **Comprehensive observability** through CloudWatch and CloudTrail
- **Cost-effective** pay-per-use model where possible
- **Compliance-ready** for CIS, NIST, SOC 2, and more
- **Scalable** foundation for enterprise AI workloads

The architecture is fully implemented in Terraform, validated, and ready for deployment.
