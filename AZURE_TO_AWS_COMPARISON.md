# Azure to AWS Translation: Zero Trust AI Factory

## Side-by-Side Comparison

This document shows the direct translation from Azure AI Foundry to AWS.

## Architecture Mapping

| Azure Component | AWS Equivalent | Implementation |
|----------------|----------------|----------------|
| **AI Platform** | | |
| Azure AI Foundry | Amazon Bedrock + SageMaker | Bedrock for foundation models, SageMaker for custom ML |
| Azure OpenAI Service | Amazon Bedrock | Anthropic Claude models available |
| Azure AI Search | Amazon OpenSearch Service | Vector search with k-NN plugin |
| **Data Services** | | |
| Cosmos DB | DynamoDB | NoSQL with streams, PITR |
| Azure Storage | S3 | Buckets for models, data, logs |
| **Network** | | |
| Virtual Network | VPC | 10.0.0.0/16 CIDR |
| Subnet | Subnet | Private + Endpoint subnets |
| NSG | Security Group | Stateful firewall rules |
| Private Endpoint | VPC Endpoint (PrivateLink) | Interface + Gateway endpoints |
| **Security** | | |
| Azure Key Vault | AWS KMS | Customer-managed keys |
| Managed Identity | IAM Role | No long-lived credentials |
| **Monitoring** | | |
| Azure Monitor | CloudWatch | Metrics, logs, alarms |
| Log Analytics | CloudWatch Logs Insights | Query language |
| Application Insights | CloudWatch + X-Ray | Distributed tracing |
| **Compliance** | | |
| Microsoft Defender | GuardDuty | Threat detection |
| Azure Security Center | Security Hub | Compliance monitoring |
| Azure Policy | AWS Config + SCPs | Governance |

## Zero Trust Implementation Comparison

### Azure Implementation
```
Azure AI Foundry
├── Public network access: Disabled
├── Private Endpoints for:
│   ├── Azure AI Services
│   ├── Storage Account
│   ├── Azure AI Search
│   └── Cosmos DB
├── Managed Identity
│   ├── User-assigned identities
│   └── System-assigned identities
├── Customer-Managed Keys (Azure Key Vault)
│   ├── Storage Account encryption
│   ├── Cosmos DB encryption
│   └── Azure AI Search encryption
└── Observability
    ├── Azure Monitor
    ├── Diagnostic settings
    └── Microsoft Defender
```

### AWS Implementation
```
AWS AI Factory
├── No public access (VPC-only)
├── VPC Endpoints for:
│   ├── Bedrock Runtime
│   ├── S3 (Gateway)
│   ├── DynamoDB (Gateway)
│   ├── SageMaker API/Runtime
│   ├── CloudWatch Logs
│   ├── Secrets Manager
│   └── KMS
├── IAM Roles
│   ├── SageMaker execution role
│   ├── Bedrock runtime role
│   └── Service-specific roles
├── Customer-Managed Keys (AWS KMS)
│   ├── S3 encryption
│   ├── DynamoDB encryption
│   ├── OpenSearch encryption
│   └── SageMaker encryption
└── Observability
    ├── CloudWatch (metrics/logs)
    ├── CloudTrail (audit)
    ├── GuardDuty (threat detection)
    └── Security Hub (compliance)
```

## Feature Parity

| Feature | Azure | AWS | Status |
|---------|-------|-----|--------|
| **Foundation Models** | Azure OpenAI | Bedrock | ✅ Feature parity |
| **Custom ML** | Azure ML | SageMaker | ✅ Feature parity |
| **Vector Search** | AI Search | OpenSearch | ✅ Feature parity |
| **NoSQL Database** | Cosmos DB | DynamoDB | ✅ Feature parity |
| **Object Storage** | Storage Account | S3 | ✅ Feature parity |
| **Private Connectivity** | Private Endpoint | VPC Endpoint | ✅ Feature parity |
| **Managed Identity** | Managed Identity | IAM Role | ✅ Feature parity |
| **Encryption** | Key Vault CMK | KMS CMK | ✅ Feature parity |
| **Threat Detection** | Defender | GuardDuty | ✅ Feature parity |
| **Compliance** | Security Center | Security Hub | ✅ Feature parity |
| **Audit Logging** | Activity Log | CloudTrail | ✅ Feature parity |

## Code Translation Examples

### Azure: Creating a Private Endpoint

```hcl
# Azure Terraform
resource "azurerm_private_endpoint" "ai_services" {
  name                = "pe-ai-services"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  subnet_id           = azurerm_subnet.endpoints.id

  private_service_connection {
    name                           = "psc-ai-services"
    private_connection_resource_id = azurerm_cognitive_account.main.id
    subresource_names              = ["account"]
    is_manual_connection           = false
  }
}
```

### AWS: Creating a VPC Endpoint

```hcl
# AWS Terraform
resource "aws_vpc_endpoint" "bedrock" {
  vpc_id              = aws_vpc.main.id
  service_name        = "com.amazonaws.us-east-1.bedrock-runtime"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = aws_subnet.endpoint[*].id
  security_group_ids  = [aws_security_group.vpc_endpoints.id]
  private_dns_enabled = true
}
```

## API Usage Comparison

### Azure OpenAI (Python)

```python
import openai
from azure.identity import DefaultAzureCredential

# Azure AD authentication
credential = DefaultAzureCredential()
token = credential.get_token("https://cognitiveservices.azure.com/.default")

# Azure OpenAI client
openai.api_type = "azure_ad"
openai.api_key = token.token
openai.api_base = "https://my-ai-service.openai.azure.com"
openai.api_version = "2024-02-01"

# Call model
response = openai.ChatCompletion.create(
    engine="gpt-4",
    messages=[{"role": "user", "content": "Hello!"}]
)
```

### Amazon Bedrock (Python)

```python
import boto3
import json

# IAM role authentication (automatic)
bedrock = boto3.client('bedrock-runtime', region_name='us-east-1')

# Call model
response = bedrock.invoke_model(
    modelId='anthropic.claude-3-sonnet-20240229-v1:0',
    body=json.dumps({
        "anthropic_version": "bedrock-2023-05-31",
        "max_tokens": 1024,
        "messages": [
            {"role": "user", "content": "Hello!"}
        ]
    })
)

result = json.loads(response['body'].read())
print(result['content'][0]['text'])
```

## Cost Comparison (Approximate Monthly, US East)

| Service | Azure | AWS | Difference |
|---------|-------|-----|------------|
| **Compute/AI Platform** | | | |
| AI Platform (Studio) | ~$0 (AI Foundry) | ~$0 (SageMaker Domain) | Equal |
| Search (3 replicas) | ~$500 (AI Search S1) | ~$500 (OpenSearch r6g.large × 3) | Equal |
| **Data** | | | |
| NoSQL (light usage) | ~$5 (Cosmos DB) | ~$5 (DynamoDB on-demand) | Equal |
| Object Storage (100 GB) | ~$2 (Storage Account) | ~$3 (S3 Standard) | AWS +$1 |
| **Network** | | | |
| Private Endpoints (7) | ~$49 (7 endpoints) | ~$50 (7 interface endpoints) | Equal |
| **Security** | | | |
| Encryption Keys | ~$0 (Key Vault keys) | ~$6 (6 KMS keys) | AWS +$6 |
| Threat Detection | ~$30 (Defender) | ~$30 (GuardDuty) | Equal |
| Compliance | ~$10 (Security Center) | ~$10 (Security Hub) | Equal |
| Audit Logging | ~$5 (Log Analytics) | ~$5 (CloudWatch Logs) | Equal |
| **Total** | **~$601/month** | **~$609/month** | **AWS +$8** |

**Notes:**
- Costs exclude AI model usage (pay-per-token on both platforms)
- Costs exclude ML training/inference compute (pay-per-hour on both)
- AWS KMS charges $1/key/month (Azure Key Vault keys are free)
- Very similar overall cost structure

## Migration Path

If migrating from Azure to AWS:

### Phase 1: Infrastructure (Week 1)
1. Deploy VPC and subnets
2. Create VPC endpoints
3. Set up KMS keys
4. Deploy S3 buckets
5. Deploy DynamoDB tables
6. Deploy OpenSearch cluster

### Phase 2: AI Services (Week 2)
1. Request Bedrock model access
2. Deploy SageMaker domain
3. Migrate model artifacts to S3
4. Migrate metadata to DynamoDB
5. Rebuild search indexes in OpenSearch

### Phase 3: Security & Monitoring (Week 3)
1. Enable CloudTrail
2. Enable GuardDuty
3. Enable Security Hub
4. Configure CloudWatch alarms
5. Set up SNS notifications

### Phase 4: Application Integration (Week 4)
1. Update application code (API calls)
2. Test model inference
3. Validate search functionality
4. Performance testing
5. Security validation

### Phase 5: Cutover
1. Final data sync
2. DNS cutover (if applicable)
3. Monitor for issues
4. Decommission Azure resources

## Key Differences to Note

### 1. Authentication
- **Azure:** Azure AD tokens, Managed Identity
- **AWS:** IAM roles, SigV4 signing
- **Impact:** Application code needs authentication changes

### 2. Networking
- **Azure:** Service Tags, Private Endpoints
- **AWS:** Security Groups, VPC Endpoints
- **Impact:** Similar concepts, different implementation

### 3. Foundation Models
- **Azure:** GPT-4, GPT-3.5 (OpenAI)
- **AWS:** Claude, Titan, Llama (multiple providers)
- **Impact:** Model selection differs, may need prompt adjustments

### 4. Pricing Model
- **Azure:** Per-hour for many services
- **AWS:** Mix of per-hour, per-request, per-GB
- **Impact:** Similar overall cost, different granularity

### 5. Regional Availability
- **Azure:** AI Foundry available in select regions
- **AWS:** Bedrock available in select regions
- **Impact:** Check region availability before deployment

## Advantages of AWS Implementation

### 1. Bedrock Multi-Provider Access
- Multiple foundation model providers (Anthropic, Meta, Cohere, AI21)
- No vendor lock-in to single model provider
- Easy A/B testing of different models

### 2. S3 Ecosystem
- Mature ecosystem (10+ years)
- Rich integrations (Athena, Glue, EMR)
- Proven at massive scale

### 3. DynamoDB Streams
- Native change data capture
- Lambda integration for real-time processing
- No separate service required

### 4. VPC Endpoint Flexibility
- Gateway endpoints (S3, DynamoDB) are free
- Interface endpoints for all services
- More granular control

### 5. IAM Roles Everywhere
- Consistent identity model
- Fine-grained permissions
- No credential storage needed

## Advantages of Azure Implementation

### 1. Azure OpenAI Service
- Direct access to latest OpenAI models
- Same models as ChatGPT
- Microsoft partnership benefits

### 2. AI Foundry Integration
- Unified AI platform
- Prompt flow for orchestration
- Integrated evaluation tools

### 3. Azure AD Integration
- Enterprise identity integration
- Conditional access policies
- MFA built-in

### 4. Cosmos DB Features
- Global distribution (turnkey)
- Multi-model support (SQL, MongoDB, Cassandra)
- <10ms read/write latency

### 5. Azure Monitor
- Unified monitoring platform
- Log Analytics query language
- Built-in dashboards

## Conclusion

Both implementations achieve the same Zero Trust security posture with feature parity across all critical areas. The choice between Azure and AWS often comes down to:

1. **Existing cloud footprint** - Use the cloud you're already in
2. **Model preferences** - OpenAI models (Azure) vs. Claude/Llama (AWS)
3. **Team expertise** - Azure vs. AWS knowledge
4. **Pricing** - Nearly identical for this architecture
5. **Regional availability** - Check where services are available

The AWS implementation provided here is production-ready and implements all the same Zero Trust principles as the Azure version.
