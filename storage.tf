#==========================================
# S3 Buckets - Zero Trust Configuration
# All buckets: private, encrypted, versioned, logged
#==========================================

resource "random_id" "bucket_suffix" {
  byte_length = 4
}

resource "aws_s3_bucket" "ai_factory" {
  for_each = local.s3_buckets

  bucket = "${each.value.name}-${random_id.bucket_suffix.hex}"

  tags = {
    Name        = each.value.name
    Description = each.value.description
  }
}

# Block all public access
resource "aws_s3_bucket_public_access_block" "ai_factory" {
  for_each = aws_s3_bucket.ai_factory

  bucket = each.value.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Enable versioning
resource "aws_s3_bucket_versioning" "ai_factory" {
  for_each = aws_s3_bucket.ai_factory

  bucket = each.value.id

  versioning_configuration {
    status = var.s3_versioning_enabled ? "Enabled" : "Disabled"
  }
}

# Server-side encryption with CMK
resource "aws_s3_bucket_server_side_encryption_configuration" "ai_factory" {
  for_each = aws_s3_bucket.ai_factory

  bucket = each.value.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.s3.arn
    }
    bucket_key_enabled = true
  }
}

# Enforce HTTPS-only access
resource "aws_s3_bucket_policy" "ai_factory" {
  for_each = aws_s3_bucket.ai_factory

  bucket = each.value.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "DenyInsecureTransport"
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:*"
        Resource = [
          each.value.arn,
          "${each.value.arn}/*"
        ]
        Condition = {
          Bool = {
            "aws:SecureTransport" = "false"
          }
        }
      }
    ]
  })
}

# Enable logging for all buckets (except logs bucket)
resource "aws_s3_bucket_logging" "ai_factory" {
  for_each = { for k, v in aws_s3_bucket.ai_factory : k => v if k != "logs" }

  bucket = each.value.id

  target_bucket = aws_s3_bucket.ai_factory["logs"].id
  target_prefix = "${each.key}/"
}

# Lifecycle policies for cost optimization
resource "aws_s3_bucket_lifecycle_configuration" "ai_factory" {
  for_each = aws_s3_bucket.ai_factory

  bucket = each.value.id

  rule {
    id     = "transition-old-versions"
    status = "Enabled"

    filter {}

    noncurrent_version_transition {
      noncurrent_days = 30
      storage_class   = "STANDARD_IA"
    }

    noncurrent_version_transition {
      noncurrent_days = 90
      storage_class   = "GLACIER_IR"
    }

    noncurrent_version_expiration {
      noncurrent_days = 365
    }
  }

  rule {
    id     = "abort-incomplete-uploads"
    status = "Enabled"

    filter {}

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }
}

# Enable GuardDuty for S3 protection
resource "aws_guardduty_detector" "main" {
  count = var.enable_guardduty ? 1 : 0

  enable = true

  datasources {
    s3_logs {
      enable = true
    }
    kubernetes {
      audit_logs {
        enable = true
      }
    }
  }

  tags = {
    Name = "${local.name_prefix}-guardduty"
  }
}
