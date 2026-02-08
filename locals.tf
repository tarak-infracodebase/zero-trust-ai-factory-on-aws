locals {
  # Resource naming convention
  name_prefix = "${var.project_name}-${var.environment}"

  # Common tags applied to all resources
  common_tags = {
    Project      = var.project_name
    Environment  = var.environment
    ManagedBy    = "Terraform"
    Architecture = "ZeroTrustAIFactory"
  }

  # Availability zones for multi-AZ deployment
  availability_zones = slice(data.aws_availability_zones.available.names, 0, 3)

  # Subnet CIDR calculations
  private_subnet_cidrs = [
    cidrsubnet(var.vpc_cidr, 4, 0),
    cidrsubnet(var.vpc_cidr, 4, 1),
    cidrsubnet(var.vpc_cidr, 4, 2),
  ]

  endpoint_subnet_cidrs = [
    cidrsubnet(var.vpc_cidr, 4, 3),
    cidrsubnet(var.vpc_cidr, 4, 4),
    cidrsubnet(var.vpc_cidr, 4, 5),
  ]

  # S3 buckets configuration
  s3_buckets = {
    ai_models = {
      name        = "${local.name_prefix}-ai-models"
      description = "AI models and artifacts storage"
    }
    training_data = {
      name        = "${local.name_prefix}-training-data"
      description = "Training datasets and raw data"
    }
    processed_data = {
      name        = "${local.name_prefix}-processed-data"
      description = "Processed and curated datasets"
    }
    logs = {
      name        = "${local.name_prefix}-logs"
      description = "Centralized logging bucket"
    }
  }
}
