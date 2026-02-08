#==========================================
# LAYER 4: APPLICATION SERVICES (continued)
# Amazon SageMaker - ML Platform
#
# Purpose: Custom model training, deployment, and MLOps
# Dependencies: Layer 3 (S3, DynamoDB), Layer 2 (KMS, IAM, VPC endpoints), Layer 1 (VPC)
# Components: SageMaker Domain, IAM roles, CloudWatch logs
#==========================================

# SageMaker execution role
resource "aws_iam_role" "sagemaker" {
  name = "${local.name_prefix}-sagemaker-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "sagemaker.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Name = "${local.name_prefix}-sagemaker-role"
  }
}

# SageMaker policy for S3 access
# S3 object operations require bucket ARN with /* suffix to access all objects
# Resource is scoped to specific buckets (not wildcard buckets) - this is best practice
resource "aws_iam_role_policy" "sagemaker_s3" { #tfsec:ignore:aws-iam-no-policy-wildcards
  name = "${local.name_prefix}-sagemaker-s3-policy"
  role = aws_iam_role.sagemaker.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
          "s3:ListBucket"
        ]
        Resource = [
          for bucket in aws_s3_bucket.ai_factory : "${bucket.arn}/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "s3:ListBucket"
        ]
        Resource = [
          for bucket in aws_s3_bucket.ai_factory : bucket.arn
        ]
      }
    ]
  })
}

# SageMaker policy for KMS access
resource "aws_iam_role_policy" "sagemaker_kms" {
  name = "${local.name_prefix}-sagemaker-kms-policy"
  role = aws_iam_role.sagemaker.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:Encrypt",
          "kms:GenerateDataKey",
          "kms:DescribeKey"
        ]
        Resource = [
          aws_kms_key.s3.arn,
          aws_kms_key.sagemaker.arn
        ]
      }
    ]
  })
}

# SageMaker policy for CloudWatch Logs
resource "aws_iam_role_policy" "sagemaker_logs" {
  name = "${local.name_prefix}-sagemaker-logs-policy"
  role = aws_iam_role.sagemaker.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:DescribeLogStreams"
        ]
        Resource = "arn:aws:logs:${var.aws_region}:${data.aws_caller_identity.current.account_id}:log-group:/aws/sagemaker/*"
      }
    ]
  })
}

# SageMaker policy for ECR access
# ECR GetAuthorizationToken does not support resource-level permissions per AWS documentation
# Must use wildcard resource for authentication action
resource "aws_iam_role_policy" "sagemaker_ecr" { #tfsec:ignore:aws-iam-no-policy-wildcards
  name = "${local.name_prefix}-sagemaker-ecr-policy"
  role = aws_iam_role.sagemaker.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ecr:GetAuthorizationToken"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage"
        ]
        Resource = "arn:aws:ecr:${var.aws_region}:${data.aws_caller_identity.current.account_id}:repository/*"
      }
    ]
  })
}

# SageMaker Domain for SageMaker Studio
resource "aws_sagemaker_domain" "main" {
  domain_name = local.name_prefix
  auth_mode   = "IAM"
  vpc_id      = aws_vpc.main.id
  subnet_ids  = aws_subnet.private[*].id

  default_user_settings {
    execution_role  = aws_iam_role.sagemaker.arn
    security_groups = [aws_security_group.sagemaker.id]

    # Disable internet access (use VPC endpoints)
    sharing_settings {
      notebook_output_option = "Disabled"
    }

    # Enable encryption
    jupyter_server_app_settings {
      default_resource_spec {
        instance_type = "system"
      }
    }

    kernel_gateway_app_settings {
      default_resource_spec {
        instance_type = "ml.t3.medium"
      }
    }
  }

  default_space_settings {
    execution_role  = aws_iam_role.sagemaker.arn
    security_groups = [aws_security_group.sagemaker.id]
  }

  kms_key_id = aws_kms_key.sagemaker.id

  tags = {
    Name = "${local.name_prefix}-sagemaker-domain"
  }
}

# Security group for SageMaker
resource "aws_security_group" "sagemaker" {
  name        = "${local.name_prefix}-sagemaker-sg"
  description = "Security group for SageMaker"
  vpc_id      = aws_vpc.main.id

  # Allow HTTPS to VPC endpoints
  egress {
    description     = "HTTPS to VPC endpoints"
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    security_groups = [aws_security_group.vpc_endpoints.id]
  }

  # Allow internal communication
  ingress {
    description = "Internal communication"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    self        = true
  }

  egress {
    description = "Internal communication"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    self        = true
  }

  tags = {
    Name = "${local.name_prefix}-sagemaker-sg"
  }
}

# Security group rule: SageMaker egress to OpenSearch (separate resource to avoid circular dependency)
resource "aws_security_group_rule" "sagemaker_to_opensearch" {
  type                     = "egress"
  from_port                = 443
  to_port                  = 443
  protocol                 = "tcp"
  security_group_id        = aws_security_group.sagemaker.id
  source_security_group_id = aws_security_group.opensearch.id
  description              = "HTTPS to OpenSearch"
}

# CloudWatch log group for SageMaker
resource "aws_cloudwatch_log_group" "sagemaker" {
  name              = "/aws/sagemaker/${local.name_prefix}"
  retention_in_days = var.cloudwatch_log_retention_days
  kms_key_id        = aws_kms_key.cloudwatch.arn

  tags = {
    Name = "${local.name_prefix}-sagemaker-logs"
  }
}
