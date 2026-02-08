#==========================================
# LAYER 3: DATA STORAGE (continued)
# DynamoDB Tables - NoSQL Database
#
# Purpose: Store AI metadata, training jobs, inference logs
# Dependencies: Layer 2 (KMS keys), Layer 1 (VPC endpoints)
# Tables: ai_metadata, training_jobs, inference_logs
#==========================================

resource "aws_dynamodb_table" "ai_metadata" {
  name             = "${local.name_prefix}-ai-metadata"
  billing_mode     = "PAY_PER_REQUEST"
  hash_key         = "ModelId"
  range_key        = "Version"
  stream_enabled   = true
  stream_view_type = "NEW_AND_OLD_IMAGES"

  attribute {
    name = "ModelId"
    type = "S"
  }

  attribute {
    name = "Version"
    type = "S"
  }

  attribute {
    name = "Status"
    type = "S"
  }

  # Global secondary index for querying by status
  global_secondary_index {
    name            = "StatusIndex"
    hash_key        = "Status"
    projection_type = "ALL"
  }

  # Enable point-in-time recovery
  point_in_time_recovery {
    enabled = var.dynamodb_point_in_time_recovery
  }

  # Server-side encryption with CMK
  server_side_encryption {
    enabled     = true
    kms_key_arn = aws_kms_key.dynamodb.arn
  }

  tags = {
    Name        = "${local.name_prefix}-ai-metadata"
    Description = "AI model metadata and versioning"
  }
}

resource "aws_dynamodb_table" "training_jobs" {
  name         = "${local.name_prefix}-training-jobs"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "JobId"
  range_key    = "Timestamp"

  attribute {
    name = "JobId"
    type = "S"
  }

  attribute {
    name = "Timestamp"
    type = "N"
  }

  attribute {
    name = "Status"
    type = "S"
  }

  global_secondary_index {
    name            = "StatusIndex"
    hash_key        = "Status"
    range_key       = "Timestamp"
    projection_type = "ALL"
  }

  point_in_time_recovery {
    enabled = var.dynamodb_point_in_time_recovery
  }

  server_side_encryption {
    enabled     = true
    kms_key_arn = aws_kms_key.dynamodb.arn
  }

  tags = {
    Name        = "${local.name_prefix}-training-jobs"
    Description = "Training job tracking and history"
  }
}

resource "aws_dynamodb_table" "inference_logs" {
  name         = "${local.name_prefix}-inference-logs"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "RequestId"
  range_key    = "Timestamp"

  attribute {
    name = "RequestId"
    type = "S"
  }

  attribute {
    name = "Timestamp"
    type = "N"
  }

  # TTL for automatic cleanup of old logs
  ttl {
    attribute_name = "ExpiresAt"
    enabled        = true
  }

  point_in_time_recovery {
    enabled = var.dynamodb_point_in_time_recovery
  }

  server_side_encryption {
    enabled     = true
    kms_key_arn = aws_kms_key.dynamodb.arn
  }

  tags = {
    Name        = "${local.name_prefix}-inference-logs"
    Description = "Inference request logs and audit trail"
  }
}

# CloudWatch alarms for DynamoDB monitoring
resource "aws_cloudwatch_metric_alarm" "dynamodb_read_throttle" {
  for_each = {
    ai_metadata    = aws_dynamodb_table.ai_metadata.name
    training_jobs  = aws_dynamodb_table.training_jobs.name
    inference_logs = aws_dynamodb_table.inference_logs.name
  }

  alarm_name          = "${each.value}-read-throttle"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "ReadThrottleEvents"
  namespace           = "AWS/DynamoDB"
  period              = 300
  statistic           = "Sum"
  threshold           = 10
  alarm_description   = "DynamoDB read throttling detected for ${each.value}"
  treat_missing_data  = "notBreaching"

  dimensions = {
    TableName = each.value
  }

  tags = {
    Name = "${each.value}-read-throttle-alarm"
  }
}

resource "aws_cloudwatch_metric_alarm" "dynamodb_write_throttle" {
  for_each = {
    ai_metadata    = aws_dynamodb_table.ai_metadata.name
    training_jobs  = aws_dynamodb_table.training_jobs.name
    inference_logs = aws_dynamodb_table.inference_logs.name
  }

  alarm_name          = "${each.value}-write-throttle"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "WriteThrottleEvents"
  namespace           = "AWS/DynamoDB"
  period              = 300
  statistic           = "Sum"
  threshold           = 10
  alarm_description   = "DynamoDB write throttling detected for ${each.value}"
  treat_missing_data  = "notBreaching"

  dimensions = {
    TableName = each.value
  }

  tags = {
    Name = "${each.value}-write-throttle-alarm"
  }
}
