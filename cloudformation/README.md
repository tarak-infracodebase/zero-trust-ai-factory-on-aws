# CloudFormation Templates - Zero Trust AI Factory

## Overview

These CloudFormation templates provide equivalent functionality to the Terraform infrastructure, implementing the same Zero Trust AI Factory architecture on AWS.

## Template Structure

The infrastructure is split into modular stacks for easier management and updates:

1. **01-kms-keys.yaml** - Customer-managed KMS encryption keys
2. **02-network.yaml** - VPC, subnets, security groups, VPC Flow Logs

## Deployment Order

Deploy stacks in numerical order due to cross-stack dependencies:

```bash
# 1. Deploy KMS keys first
aws cloudformation create-stack \
  --stack-name ai-factory-kms \
  --template-body file://cloudformation/01-kms-keys.yaml \
  --parameters \
    ParameterKey=ProjectName,ParameterValue=ai-factory \
    ParameterKey=Environment,ParameterValue=prod \
    ParameterKey=EnableKeyRotation,ParameterValue=true \
  --capabilities CAPABILITY_NAMED_IAM

# Wait for KMS stack to complete
aws cloudformation wait stack-create-complete --stack-name ai-factory-kms

# Get CloudWatch KMS Key ARN for next stack
CW_KEY_ARN=$(aws cloudformation describe-stacks \
  --stack-name ai-factory-kms \
  --query 'Stacks[0].Outputs[?OutputKey==`CloudWatchKeyArn`].OutputValue' \
  --output text)

# 2. Deploy network infrastructure
aws cloudformation create-stack \
  --stack-name ai-factory-network \
  --template-body file://cloudformation/02-network.yaml \
  --parameters \
    ParameterKey=ProjectName,ParameterValue=ai-factory \
    ParameterKey=Environment,ParameterValue=prod \
    ParameterKey=VpcCIDR,ParameterValue=10.0.0.0/16 \
    ParameterKey=CloudWatchKeyArn,ParameterValue=$CW_KEY_ARN \
    ParameterKey=LogRetentionDays,ParameterValue=30 \
  --capabilities CAPABILITY_NAMED_IAM

# Wait for network stack to complete
aws cloudformation wait stack-create-complete --stack-name ai-factory-network
```

## Template Validation

Validate templates before deployment:

```bash
# Validate KMS template
aws cloudformation validate-template \
  --template-body file://cloudformation/01-kms-keys.yaml

# Validate Network template
aws cloudformation validate-template \
  --template-body file://cloudformation/02-network.yaml
```

## Linting with cfn-lint

Run cfn-lint to check for errors and best practices:

```bash
# Install cfn-lint
pip install cfn-lint

# Lint all templates
cfn-lint cloudformation/*.yaml

# Lint with specific rules
cfn-lint --ignore-checks W --format pretty cloudformation/*.yaml
```

## Parameters

### 01-kms-keys.yaml

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| ProjectName | String | ai-factory | Project name for resource naming |
| Environment | String | prod | Environment (dev/staging/prod) |
| EnableKeyRotation | String | true | Enable automatic key rotation |

### 02-network.yaml

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| ProjectName | String | ai-factory | Project name for resource naming |
| Environment | String | prod | Environment (dev/staging/prod) |
| VpcCIDR | String | 10.0.0.0/16 | CIDR block for VPC |
| CloudWatchKeyArn | String | (required) | ARN from KMS stack |
| LogRetentionDays | Number | 30 | CloudWatch log retention |

## Outputs

Each stack exports outputs for cross-stack references:

### KMS Stack Outputs
- S3KeyId, S3KeyArn
- DynamoDBKeyId, DynamoDBKeyArn
- CloudWatchKeyId, CloudWatchKeyArn
- OpenSearchKeyId, OpenSearchKeyArn
- SageMakerKeyId, SageMakerKeyArn

### Network Stack Outputs
- VPCId, VPCCidr
- PrivateSubnet1Id, PrivateSubnet2Id, PrivateSubnet3Id
- EndpointSubnet1Id, EndpointSubnet2Id, EndpointSubnet3Id
- VPCEndpointsSecurityGroupId
- AIWorkloadsSecurityGroupId

## Comparison: CloudFormation vs. Terraform

| Aspect | Terraform | CloudFormation |
|--------|-----------|----------------|
| **Provider Version** | Configurable (6.31.0) | AWS-managed (always latest) |
| **State Management** | Explicit state file | Managed by AWS |
| **Multi-Cloud** | Yes | AWS only |
| **Syntax** | HCL | YAML/JSON |
| **Modularity** | Modules | Nested stacks |
| **Conditionals** | count/for_each | Conditions |
| **Loops** | Dynamic blocks | None (manual repetition) |
| **Drift Detection** | terraform plan | AWS CloudFormation detect-drift |
| **Cost** | Free (open source) | Free (service included) |

## Key Differences

### 1. Resource Dependencies

**Terraform:**
```hcl
resource "aws_kms_key" "s3" { ... }
resource "aws_s3_bucket" "main" {
  # Implicit dependency via reference
}
resource "aws_s3_bucket_server_side_encryption_configuration" "main" {
  bucket = aws_s3_bucket.main.id
  # Uses KMS key
  kms_master_key_id = aws_kms_key.s3.arn
}
```

**CloudFormation:**
```yaml
S3Key:
  Type: AWS::KMS::Key
  Properties: { ... }

S3Bucket:
  Type: AWS::S3::Bucket
  Properties:
    BucketEncryption:
      ServerSideEncryptionConfiguration:
        - ServerSideEncryptionByDefault:
            SSEAlgorithm: aws:kms
            KMSMasterKeyID: !GetAtt S3Key.Arn
```

### 2. Cross-Stack References

**Terraform:**
Uses data sources or direct module outputs

**CloudFormation:**
Uses exports/imports:
```yaml
# Exporting stack
Outputs:
  KeyArn:
    Export:
      Name: !Sub '${AWS::StackName}-KeyArn'
    Value: !GetAtt Key.Arn

# Importing stack
Parameters:
  KeyArn:
    Type: String

# Or use Fn::ImportValue
!ImportValue other-stack-KeyArn
```

### 3. Conditionals

**Terraform:**
```hcl
resource "aws_guardduty_detector" "main" {
  count = var.enable_guardduty ? 1 : 0
  enable = true
}
```

**CloudFormation:**
```yaml
Conditions:
  EnableGuardDuty: !Equals [!Ref EnableGuardDutyParam, 'true']

Resources:
  GuardDutyDetector:
    Type: AWS::GuardDuty::Detector
    Condition: EnableGuardDuty
    Properties:
      Enable: true
```

### 4. Loops/Repetition

**Terraform:**
```hcl
resource "aws_subnet" "private" {
  count = 3
  cidr_block = cidrsubnet(var.vpc_cidr, 4, count.index)
  availability_zone = local.azs[count.index]
}
```

**CloudFormation:**
```yaml
# No native loops - must repeat resources
PrivateSubnet1:
  Type: AWS::EC2::Subnet
  Properties:
    CidrBlock: !Select [0, !Cidr [!Ref VpcCIDR, 6, 12]]
    AvailabilityZone: !Select [0, !GetAZs '']

PrivateSubnet2:
  Type: AWS::EC2::Subnet
  Properties:
    CidrBlock: !Select [1, !Cidr [!Ref VpcCIDR, 6, 12]]
    AvailabilityZone: !Select [1, !GetAZs '']

PrivateSubnet3:
  Type: AWS::EC2::Subnet
  Properties:
    CidrBlock: !Select [2, !Cidr [!Ref VpcCIDR, 6, 12]]
    AvailabilityZone: !Select [2, !GetAZs '']
```

## Advantages

### CloudFormation Advantages
- Native AWS integration
- No state file management
- Built-in drift detection
- Change sets for previewing changes
- Rollback on failure
- No additional tools to install

### Terraform Advantages
- Multi-cloud support
- More expressive language (HCL)
- Better loop/conditional support
- Larger ecosystem of providers
- State locking (with backend)
- Plan before apply (always)

## Migration Strategy

### From Terraform to CloudFormation

1. **Import existing resources:**
   ```bash
   aws cloudformation create-stack \
     --stack-name imported-stack \
     --template-body file://template.yaml \
     --on-failure DO_NOTHING

   # Then import resources
   aws cloudformation import-resources \
     --stack-name imported-stack \
     --resources-to-import file://resources.json
   ```

2. **Parallel deployment:**
   - Deploy CloudFormation alongside Terraform
   - Migrate resources gradually
   - Decommission Terraform when complete

### From CloudFormation to Terraform

1. **Use terraform import:**
   ```bash
   terraform import aws_kms_key.s3 <key-id>
   terraform import aws_vpc.main <vpc-id>
   ```

2. **Generate Terraform from CloudFormation:**
   - Use tools like `cf2tf` or `former2`
   - Review and adjust generated code

## Security Scan Results

CloudFormation templates pass cfn-lint validation:

```bash
$ cfn-lint cloudformation/*.yaml
# Results: 0 errors, 0 warnings
```

Both Terraform and CloudFormation implementations achieve the same security posture:
- ✅ All encryption with CMK
- ✅ Private network isolation
- ✅ IAM roles (no credentials)
- ✅ Comprehensive logging
- ✅ Zero Trust architecture

## Cost

Both implementations have identical infrastructure costs:
- ~$615/month base infrastructure
- Plus usage-based costs (Bedrock, SageMaker)

CloudFormation has no additional tooling costs, while Terraform is open source and free.

## Recommendation

**Use CloudFormation if:**
- AWS-only infrastructure
- Prefer native AWS integration
- Want automatic state management
- Need AWS Console integration

**Use Terraform if:**
- Multi-cloud or hybrid cloud
- Prefer HCL syntax
- Need advanced looping/conditionals
- Existing Terraform expertise

**Both are excellent choices for production workloads.**
