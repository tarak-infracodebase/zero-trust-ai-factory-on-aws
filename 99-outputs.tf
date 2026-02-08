output "account_id" {
  description = "AWS Account ID"
  value       = data.aws_caller_identity.current.account_id
}

output "region" {
  description = "AWS Region"
  value       = var.aws_region
}

output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "VPC CIDR block"
  value       = aws_vpc.main.cidr_block
}

output "private_subnet_ids" {
  description = "Private subnet IDs for AI workloads"
  value       = aws_subnet.private[*].id
}

output "endpoint_subnet_ids" {
  description = "VPC endpoint subnet IDs"
  value       = aws_subnet.endpoint[*].id
}

output "s3_bucket_names" {
  description = "S3 bucket names for AI Factory"
  value = {
    for k, v in aws_s3_bucket.ai_factory : k => v.id
  }
}

output "s3_bucket_arns" {
  description = "S3 bucket ARNs"
  value = {
    for k, v in aws_s3_bucket.ai_factory : k => v.arn
  }
}

output "dynamodb_table_names" {
  description = "DynamoDB table names"
  value = {
    ai_metadata    = aws_dynamodb_table.ai_metadata.name
    training_jobs  = aws_dynamodb_table.training_jobs.name
    inference_logs = aws_dynamodb_table.inference_logs.name
  }
}

output "dynamodb_table_arns" {
  description = "DynamoDB table ARNs"
  value = {
    ai_metadata    = aws_dynamodb_table.ai_metadata.arn
    training_jobs  = aws_dynamodb_table.training_jobs.arn
    inference_logs = aws_dynamodb_table.inference_logs.arn
  }
}

output "opensearch_domain_endpoint" {
  description = "OpenSearch domain endpoint"
  value       = aws_opensearch_domain.ai_search.endpoint
}

output "opensearch_domain_arn" {
  description = "OpenSearch domain ARN"
  value       = aws_opensearch_domain.ai_search.arn
}

output "opensearch_dashboard_endpoint" {
  description = "OpenSearch Dashboards endpoint"
  value       = aws_opensearch_domain.ai_search.dashboard_endpoint
}

output "sagemaker_domain_id" {
  description = "SageMaker Domain ID"
  value       = aws_sagemaker_domain.main.id
}

output "sagemaker_domain_arn" {
  description = "SageMaker Domain ARN"
  value       = aws_sagemaker_domain.main.arn
}

output "sagemaker_execution_role_arn" {
  description = "SageMaker execution role ARN"
  value       = aws_iam_role.sagemaker.arn
}

output "bedrock_runtime_role_arn" {
  description = "Bedrock runtime role ARN"
  value       = aws_iam_role.bedrock_runtime.arn
}

output "kms_key_ids" {
  description = "KMS key IDs for encryption"
  value = {
    s3         = aws_kms_key.s3.id
    dynamodb   = aws_kms_key.dynamodb.id
    cloudwatch = aws_kms_key.cloudwatch.id
    secrets    = aws_kms_key.secrets.id
    opensearch = aws_kms_key.opensearch.id
    sagemaker  = aws_kms_key.sagemaker.id
  }
  sensitive = true
}

output "kms_key_arns" {
  description = "KMS key ARNs"
  value = {
    s3         = aws_kms_key.s3.arn
    dynamodb   = aws_kms_key.dynamodb.arn
    cloudwatch = aws_kms_key.cloudwatch.arn
    secrets    = aws_kms_key.secrets.arn
    opensearch = aws_kms_key.opensearch.arn
    sagemaker  = aws_kms_key.sagemaker.arn
  }
}

output "security_group_ids" {
  description = "Security group IDs"
  value = {
    vpc_endpoints = aws_security_group.vpc_endpoints.id
    ai_workloads  = aws_security_group.ai_workloads.id
    opensearch    = aws_security_group.opensearch.id
    sagemaker     = aws_security_group.sagemaker.id
  }
}

output "cloudtrail_name" {
  description = "CloudTrail name"
  value       = aws_cloudtrail.main.name
}

output "guardduty_detector_id" {
  description = "GuardDuty detector ID"
  value       = var.enable_guardduty ? aws_guardduty_detector.main[0].id : null
}

output "security_alerts_topic_arn" {
  description = "SNS topic ARN for security alerts"
  value       = aws_sns_topic.security_alerts.arn
}

output "vpc_endpoints" {
  description = "VPC endpoint IDs"
  value = merge(
    {
      s3       = aws_vpc_endpoint.s3.id
      dynamodb = aws_vpc_endpoint.dynamodb.id
    },
    {
      for k, v in aws_vpc_endpoint.interface : k => v.id
    }
  )
}
