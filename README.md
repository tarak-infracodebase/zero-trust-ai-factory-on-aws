# Zero Trust AI Factory on AWS

Production-ready infrastructure for building secure, scalable AI systems on AWS using Terraform.

## Project Structure

```
.
├── terraform/           # Terraform infrastructure code
│   ├── 00-*.tf         # Configuration (providers, terraform, data, locals, variables)
│   ├── 10-*.tf         # Network layer (VPC, subnets, endpoints)
│   ├── 20-*.tf         # Platform layer (KMS encryption)
│   ├── 30-*.tf         # Data layer (S3, DynamoDB)
│   ├── 40-*.tf         # Application layer (Bedrock, SageMaker, OpenSearch)
│   ├── 50-*.tf         # Security layer (Security Hub, CloudTrail, GuardDuty)
│   └── 99-*.tf         # Outputs
├── docs/               # Documentation
│   ├── README.md                       # Detailed architecture overview
│   ├── ZERO_TRUST_ARCHITECTURE.md      # Zero Trust principles & implementation
│   ├── ARCHITECTURE_LAYERS.md          # Layer-by-layer breakdown
│   ├── README_ARCHITECTURE.md          # Diagram-to-code alignment
│   ├── DIAGRAM_GUIDE.md                # How to read the architecture diagram
│   ├── DEPLOYMENT.md                   # Deployment instructions
│   ├── QUICKSTART.md                   # Quick start guide
│   ├── SECURITY_SCORECARD_UPDATED.md   # Latest security assessment
│   └── AZURE_TO_AWS_COMPARISON.md      # Azure vs AWS service mapping
└── .infracodebase/     # Architecture diagrams
    └── zero-trust-ai-factory.json      # Interactive architecture diagram
```

## Quick Start

### Prerequisites
- AWS CLI configured with appropriate credentials
- Terraform >= 1.13
- Appropriate AWS permissions (IAM, VPC, Bedrock, SageMaker, etc.)

### Deploy

```bash
# Navigate to Terraform directory
cd terraform

# Initialize Terraform
terraform init

# Review the plan
terraform plan

# Deploy infrastructure
terraform apply
```

[📖 Full Deployment Guide](docs/DEPLOYMENT.md)

## Architecture Highlights

### Zero Trust Principles
- **No Internet Gateway** - No public internet access
- **No NAT Gateway** - No outbound internet connectivity
- **No Public Subnets** - All resources in private subnets
- **Private Endpoints Only** - VPC PrivateLink for AWS services
- **Identity-Based Access** - IAM roles with least privilege
- **Encryption Everywhere** - KMS customer-managed keys for all data
- **Comprehensive Audit** - CloudTrail logs all API calls

### Three-Plane Architecture

**1. Governance & Identity Plane**
- AWS Organizations for multi-account structure
- IAM Identity Center for centralized SSO
- Service Control Policies (SCPs) for guardrails

**2. Security & Compliance Plane**
- Security Hub (CIS, NIST, PCI-DSS benchmarks)
- CloudTrail (immutable audit logs)
- GuardDuty (ML-based threat detection)

**3. Zero Trust AI Factory (Private Execution)**
- Private VPC with no internet connectivity
- VPC endpoints for Bedrock, SageMaker, S3, DynamoDB
- Bedrock for foundation models (Claude, Titan)
- SageMaker for ML training and inference
- OpenSearch for vector search (RAG pattern)
- S3 for data storage (SSE-KMS encryption)
- DynamoDB for operational data (PITR enabled)

[📖 Detailed Architecture](docs/ZERO_TRUST_ARCHITECTURE.md)

## Security Scorecard

**Overall Achievement: 100% ✓**

- **Security Scanning**: 0 vulnerabilities detected (tfsec)
- **Code Quality**: 100% compliant with Terraform best practices
- **Architecture Alignment**: Diagram and code 100% aligned
- **Zero Trust Implementation**: All 8 principles implemented
- **Compliance Ready**: CIS, NIST, PCI-DSS, SOC 2, HIPAA

[📖 Full Security Scorecard](docs/SECURITY_SCORECARD_UPDATED.md)

## Key Features

### AI/ML Services
- Amazon Bedrock for foundation models (Claude 3.5, Titan)
- SageMaker for custom model training and deployment
- OpenSearch Service for vector search and RAG
- S3 for training data and model artifacts
- DynamoDB for metadata and state management

### Security & Compliance
- Customer-managed KMS keys with automatic rotation
- VPC endpoints (PrivateLink) for private AWS service access
- Security groups with least-privilege network rules
- CloudTrail for comprehensive audit logging
- GuardDuty for threat detection
- Security Hub for compliance monitoring

### High Availability
- Multi-AZ deployment across 3 availability zones
- S3 versioning and replication
- DynamoDB point-in-time recovery (PITR)
- OpenSearch multi-AZ cluster

## Documentation

| Document | Description |
|----------|-------------|
| [README.md](docs/README.md) | Detailed architecture overview |
| [ZERO_TRUST_ARCHITECTURE.md](docs/ZERO_TRUST_ARCHITECTURE.md) | Zero Trust design principles |
| [ARCHITECTURE_LAYERS.md](docs/ARCHITECTURE_LAYERS.md) | Layer-by-layer implementation |
| [README_ARCHITECTURE.md](docs/README_ARCHITECTURE.md) | Diagram-to-code mapping |
| [DIAGRAM_GUIDE.md](docs/DIAGRAM_GUIDE.md) | How to read architecture diagrams |
| [DEPLOYMENT.md](docs/DEPLOYMENT.md) | Deployment instructions |
| [QUICKSTART.md](docs/QUICKSTART.md) | Quick start guide |
| [SECURITY_SCORECARD_UPDATED.md](docs/SECURITY_SCORECARD_UPDATED.md) | Security assessment results |

## Cost Estimation

Estimated monthly cost for production workload (us-east-1):
- VPC & Networking: ~$50
- Bedrock (pay-per-use): Variable based on usage
- SageMaker: ~$200-500 (depends on instance types)
- OpenSearch (3-node cluster): ~$300
- S3 (1TB storage): ~$23
- DynamoDB (on-demand): ~$50
- KMS: ~$3/key
- CloudTrail & GuardDuty: ~$50

**Total: ~$676-976/month** (excluding Bedrock usage)

[📖 Detailed Cost Breakdown](docs/DEPLOYMENT.md#cost-considerations)

## Support

This is a reference architecture demonstrating Zero Trust principles for AI/ML workloads on AWS. For production deployments:

1. Review and customize security controls for your requirements
2. Adjust instance types and cluster sizes based on workload
3. Configure backup and disaster recovery procedures
4. Establish monitoring and alerting thresholds
5. Implement your organization's tagging and cost allocation strategy

## License

This infrastructure code is provided as-is for reference purposes.
