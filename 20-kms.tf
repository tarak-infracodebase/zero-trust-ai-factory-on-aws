#==========================================
# LAYER 2: PLATFORM SERVICES
# Customer-Managed KMS Encryption Keys
#
# Purpose: Provide encryption infrastructure for all layers
# Dependencies: None (independent platform service)
# Keys: S3, DynamoDB, CloudWatch, OpenSearch, SageMaker, EBS
#==========================================

# KMS key for S3 encryption
resource "aws_kms_key" "s3" {
  description             = "${local.name_prefix} - S3 encryption key"
  deletion_window_in_days = 30
  enable_key_rotation     = var.kms_key_rotation_enabled
  multi_region            = false

  tags = {
    Name    = "${local.name_prefix}-s3-key"
    Purpose = "S3Encryption"
  }
}

resource "aws_kms_alias" "s3" {
  name          = "alias/${local.name_prefix}-s3"
  target_key_id = aws_kms_key.s3.key_id
}

# KMS key for DynamoDB encryption
resource "aws_kms_key" "dynamodb" {
  description             = "${local.name_prefix} - DynamoDB encryption key"
  deletion_window_in_days = 30
  enable_key_rotation     = var.kms_key_rotation_enabled
  multi_region            = false

  tags = {
    Name    = "${local.name_prefix}-dynamodb-key"
    Purpose = "DynamoDBEncryption"
  }
}

resource "aws_kms_alias" "dynamodb" {
  name          = "alias/${local.name_prefix}-dynamodb"
  target_key_id = aws_kms_key.dynamodb.key_id
}

# KMS key for CloudWatch Logs encryption
resource "aws_kms_key" "cloudwatch" {
  description             = "${local.name_prefix} - CloudWatch Logs encryption key"
  deletion_window_in_days = 30
  enable_key_rotation     = var.kms_key_rotation_enabled
  multi_region            = false

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "Enable IAM policies"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "Allow CloudWatch Logs"
        Effect = "Allow"
        Principal = {
          Service = "logs.${var.aws_region}.amazonaws.com"
        }
        Action = [
          "kms:Encrypt",
          "kms:Decrypt",
          "kms:ReEncrypt*",
          "kms:GenerateDataKey*",
          "kms:CreateGrant",
          "kms:DescribeKey"
        ]
        Resource = "*"
        Condition = {
          ArnLike = {
            "kms:EncryptionContext:aws:logs:arn" = "arn:aws:logs:${var.aws_region}:${data.aws_caller_identity.current.account_id}:*"
          }
        }
      }
    ]
  })

  tags = {
    Name    = "${local.name_prefix}-cloudwatch-key"
    Purpose = "CloudWatchEncryption"
  }
}

resource "aws_kms_alias" "cloudwatch" {
  name          = "alias/${local.name_prefix}-cloudwatch"
  target_key_id = aws_kms_key.cloudwatch.key_id
}

# KMS key for Secrets Manager
resource "aws_kms_key" "secrets" {
  description             = "${local.name_prefix} - Secrets Manager encryption key"
  deletion_window_in_days = 30
  enable_key_rotation     = var.kms_key_rotation_enabled
  multi_region            = false

  tags = {
    Name    = "${local.name_prefix}-secrets-key"
    Purpose = "SecretsEncryption"
  }
}

resource "aws_kms_alias" "secrets" {
  name          = "alias/${local.name_prefix}-secrets"
  target_key_id = aws_kms_key.secrets.key_id
}

# KMS key for OpenSearch encryption
resource "aws_kms_key" "opensearch" {
  description             = "${local.name_prefix} - OpenSearch encryption key"
  deletion_window_in_days = 30
  enable_key_rotation     = var.kms_key_rotation_enabled
  multi_region            = false

  tags = {
    Name    = "${local.name_prefix}-opensearch-key"
    Purpose = "OpenSearchEncryption"
  }
}

resource "aws_kms_alias" "opensearch" {
  name          = "alias/${local.name_prefix}-opensearch"
  target_key_id = aws_kms_key.opensearch.key_id
}

# KMS key for SageMaker encryption
resource "aws_kms_key" "sagemaker" {
  description             = "${local.name_prefix} - SageMaker encryption key"
  deletion_window_in_days = 30
  enable_key_rotation     = var.kms_key_rotation_enabled
  multi_region            = false

  tags = {
    Name    = "${local.name_prefix}-sagemaker-key"
    Purpose = "SageMakerEncryption"
  }
}

resource "aws_kms_alias" "sagemaker" {
  name          = "alias/${local.name_prefix}-sagemaker"
  target_key_id = aws_kms_key.sagemaker.key_id
}
