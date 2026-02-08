variable "aws_region" {
  type        = string
  description = "AWS region for all resources"
  default     = "us-east-1"
}

variable "environment" {
  type        = string
  description = "Environment name (dev, staging, prod)"
  default     = "prod"
}

variable "project_name" {
  type        = string
  description = "Project name used in resource naming"
  default     = "ai-factory"
}

variable "vpc_cidr" {
  type        = string
  description = "CIDR block for VPC"
  default     = "10.0.0.0/16"
}

variable "enable_guardduty" {
  type        = bool
  description = "Enable AWS GuardDuty for threat detection"
  default     = true
}

variable "enable_security_hub" {
  type        = bool
  description = "Enable AWS Security Hub for compliance monitoring"
  default     = true
}

variable "kms_key_rotation_enabled" {
  type        = bool
  description = "Enable automatic rotation for KMS keys"
  default     = true
}

variable "s3_versioning_enabled" {
  type        = bool
  description = "Enable versioning for S3 buckets"
  default     = true
}

variable "dynamodb_point_in_time_recovery" {
  type        = bool
  description = "Enable point-in-time recovery for DynamoDB"
  default     = true
}

variable "opensearch_instance_type" {
  type        = string
  description = "Instance type for OpenSearch cluster"
  default     = "r6g.large.search"
}

variable "opensearch_instance_count" {
  type        = number
  description = "Number of instances in OpenSearch cluster"
  default     = 3
}

variable "opensearch_volume_size" {
  type        = number
  description = "EBS volume size for OpenSearch nodes (GB)"
  default     = 100
}

variable "cloudwatch_log_retention_days" {
  type        = number
  description = "CloudWatch log retention in days"
  default     = 30
}

variable "allowed_cidr_blocks" {
  type        = list(string)
  description = "CIDR blocks allowed to access the AI Factory (for VPN/bastion)"
  default     = []
}
