#==========================================
# LAYER 4: APPLICATION SERVICES
# Amazon Bedrock - Foundation Models
#
# Purpose: Access to managed foundation models (Claude, Titan, Llama)
# Dependencies: Layer 3 (S3 buckets), Layer 2 (KMS, VPC endpoints), Layer 1 (VPC)
# Models: Accessed via VPC endpoint (no internet)
#==========================================

# IAM role for Bedrock runtime access
resource "aws_iam_role" "bedrock_runtime" {
  name = "${local.name_prefix}-bedrock-runtime-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = [
            "sagemaker.amazonaws.com",
            "lambda.amazonaws.com"
          ]
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Name = "${local.name_prefix}-bedrock-runtime-role"
  }
}

# Policy for Bedrock model invocation
# Wildcard is required - Bedrock foundation models use wildcard ARNs by AWS design
# Resource: arn:aws:bedrock:region::foundation-model/* is the correct format per AWS documentation
resource "aws_iam_role_policy" "bedrock_invoke" { #tfsec:ignore:aws-iam-no-policy-wildcards
  name = "${local.name_prefix}-bedrock-invoke-policy"
  role = aws_iam_role.bedrock_runtime.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "bedrock:InvokeModel",
          "bedrock:InvokeModelWithResponseStream"
        ]
        Resource = "arn:aws:bedrock:${var.aws_region}::foundation-model/*"
      }
    ]
  })
}

# Policy for Bedrock to access S3 (for custom models)
resource "aws_iam_role_policy" "bedrock_s3" {
  name = "${local.name_prefix}-bedrock-s3-policy"
  role = aws_iam_role.bedrock_runtime.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject"
        ]
        Resource = [
          "${aws_s3_bucket.ai_factory["ai_models"].arn}/*",
          "${aws_s3_bucket.ai_factory["processed_data"].arn}/*"
        ]
      }
    ]
  })
}

# CloudWatch log group for Bedrock
resource "aws_cloudwatch_log_group" "bedrock" {
  name              = "/aws/bedrock/${local.name_prefix}"
  retention_in_days = var.cloudwatch_log_retention_days
  kms_key_id        = aws_kms_key.cloudwatch.arn

  tags = {
    Name = "${local.name_prefix}-bedrock-logs"
  }
}

# Note: Bedrock model access is controlled through AWS service quotas
# Request access to specific models through the AWS Console or CLI
# Example models: Claude, Titan, Llama, Jurassic, etc.
