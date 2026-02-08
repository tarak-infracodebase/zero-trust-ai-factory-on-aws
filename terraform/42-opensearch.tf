#==========================================
# LAYER 4: APPLICATION SERVICES (continued)
# Amazon OpenSearch - Vector Search
#
# Purpose: Vector search for AI embeddings and semantic search
# Dependencies: Layer 2 (KMS, IAM), Layer 1 (VPC, subnets, security groups)
# Features: 3-node cluster, fine-grained access control, audit logging
#==========================================

resource "aws_opensearch_domain" "ai_search" {
  domain_name    = "${local.name_prefix}-search"
  engine_version = "OpenSearch_2.11"

  cluster_config {
    instance_type            = var.opensearch_instance_type
    instance_count           = var.opensearch_instance_count
    dedicated_master_enabled = var.opensearch_instance_count >= 3
    dedicated_master_type    = var.opensearch_instance_count >= 3 ? "r6g.large.search" : null
    dedicated_master_count   = var.opensearch_instance_count >= 3 ? 3 : null
    zone_awareness_enabled   = var.opensearch_instance_count >= 2

    dynamic "zone_awareness_config" {
      for_each = var.opensearch_instance_count >= 2 ? [1] : []
      content {
        availability_zone_count = min(var.opensearch_instance_count, 3)
      }
    }
  }

  ebs_options {
    ebs_enabled = true
    volume_size = var.opensearch_volume_size
    volume_type = "gp3"
    iops        = 3000
    throughput  = 125
  }

  # Enable encryption at rest with CMK
  encrypt_at_rest {
    enabled    = true
    kms_key_id = aws_kms_key.opensearch.arn
  }

  # Enable node-to-node encryption
  node_to_node_encryption {
    enabled = true
  }

  # Enforce HTTPS
  domain_endpoint_options {
    enforce_https       = true
    tls_security_policy = "Policy-Min-TLS-1-2-2019-07"

    # VPC-only access (no public endpoint)
    custom_endpoint_enabled = false
  }

  # Deploy inside VPC
  vpc_options {
    subnet_ids         = slice(aws_subnet.private[*].id, 0, min(var.opensearch_instance_count, 3))
    security_group_ids = [aws_security_group.opensearch.id]
  }

  # Advanced security options (fine-grained access control)
  advanced_security_options {
    enabled                        = true
    internal_user_database_enabled = false
    anonymous_auth_enabled         = false

    master_user_options {
      master_user_arn = aws_iam_role.opensearch_master.arn
    }
  }

  # Enable audit logs
  log_publishing_options {
    cloudwatch_log_group_arn = aws_cloudwatch_log_group.opensearch_audit.arn
    log_type                 = "AUDIT_LOGS"
  }

  log_publishing_options {
    cloudwatch_log_group_arn = aws_cloudwatch_log_group.opensearch_application.arn
    log_type                 = "ES_APPLICATION_LOGS"
  }

  log_publishing_options {
    cloudwatch_log_group_arn = aws_cloudwatch_log_group.opensearch_index_slow.arn
    log_type                 = "INDEX_SLOW_LOGS"
  }

  # Automated snapshots
  snapshot_options {
    automated_snapshot_start_hour = 2
  }

  # Advanced options
  advanced_options = {
    "rest.action.multi.allow_explicit_index" = "true"
    "override_main_response_version"         = "false"
  }

  tags = {
    Name        = "${local.name_prefix}-opensearch"
    Description = "Vector search for AI embeddings"
  }

  depends_on = [
    aws_iam_service_linked_role.opensearch
  ]
}

# Service-linked role for OpenSearch
resource "aws_iam_service_linked_role" "opensearch" {
  aws_service_name = "opensearchservice.amazonaws.com"
}

# Security group for OpenSearch
resource "aws_security_group" "opensearch" {
  name        = "${local.name_prefix}-opensearch-sg"
  description = "Security group for OpenSearch cluster"
  vpc_id      = aws_vpc.main.id

  # Allow HTTPS from AI workloads
  ingress {
    description     = "HTTPS from AI workloads"
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    security_groups = [aws_security_group.ai_workloads.id]
  }

  # Allow internal cluster communication
  ingress {
    description = "Internal cluster communication"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    self        = true
  }

  egress {
    description = "Internal cluster communication"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    self        = true
  }

  tags = {
    Name = "${local.name_prefix}-opensearch-sg"
  }
}

# Security group rule: OpenSearch ingress from SageMaker (separate resource to avoid circular dependency)
resource "aws_security_group_rule" "opensearch_from_sagemaker" {
  type                     = "ingress"
  from_port                = 443
  to_port                  = 443
  protocol                 = "tcp"
  security_group_id        = aws_security_group.opensearch.id
  source_security_group_id = aws_security_group.sagemaker.id
  description              = "HTTPS from SageMaker (for RAG vector queries)"
}

# CloudWatch log groups for OpenSearch
resource "aws_cloudwatch_log_group" "opensearch_audit" {
  name              = "/aws/opensearch/${local.name_prefix}/audit"
  retention_in_days = var.cloudwatch_log_retention_days
  kms_key_id        = aws_kms_key.cloudwatch.arn

  tags = {
    Name = "${local.name_prefix}-opensearch-audit-logs"
  }
}

resource "aws_cloudwatch_log_group" "opensearch_application" {
  name              = "/aws/opensearch/${local.name_prefix}/application"
  retention_in_days = var.cloudwatch_log_retention_days
  kms_key_id        = aws_kms_key.cloudwatch.arn

  tags = {
    Name = "${local.name_prefix}-opensearch-app-logs"
  }
}

resource "aws_cloudwatch_log_group" "opensearch_index_slow" {
  name              = "/aws/opensearch/${local.name_prefix}/index-slow"
  retention_in_days = var.cloudwatch_log_retention_days
  kms_key_id        = aws_kms_key.cloudwatch.arn

  tags = {
    Name = "${local.name_prefix}-opensearch-slow-logs"
  }
}

# CloudWatch log resource policy for OpenSearch
resource "aws_cloudwatch_log_resource_policy" "opensearch" {
  policy_name = "${local.name_prefix}-opensearch-logs"

  policy_document = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "es.amazonaws.com"
        }
        Action = [
          "logs:PutLogEvents",
          "logs:CreateLogStream"
        ]
        Resource = [
          "${aws_cloudwatch_log_group.opensearch_audit.arn}:*",
          "${aws_cloudwatch_log_group.opensearch_application.arn}:*",
          "${aws_cloudwatch_log_group.opensearch_index_slow.arn}:*"
        ]
      }
    ]
  })
}

# IAM role for OpenSearch master user
resource "aws_iam_role" "opensearch_master" {
  name = "${local.name_prefix}-opensearch-master-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          AWS = data.aws_caller_identity.current.arn
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Name = "${local.name_prefix}-opensearch-master-role"
  }
}
