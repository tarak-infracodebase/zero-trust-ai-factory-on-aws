#==========================================
# LAYER 1: NETWORK FOUNDATION (continued)
# VPC Endpoints - Private AWS Service Connectivity
#
# Purpose: Enable private access to AWS services (no internet)
# Dependencies: Layer 1 (VPC, subnets, security groups)
#==========================================

# S3 Gateway Endpoint (free, for S3 access)
resource "aws_vpc_endpoint" "s3" {
  vpc_id            = aws_vpc.main.id
  service_name      = "com.amazonaws.${var.aws_region}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = concat(aws_route_table.private[*].id, [aws_route_table.endpoint.id])

  tags = {
    Name = "${local.name_prefix}-s3-endpoint"
  }
}

# DynamoDB Gateway Endpoint (free, for DynamoDB access)
resource "aws_vpc_endpoint" "dynamodb" {
  vpc_id            = aws_vpc.main.id
  service_name      = "com.amazonaws.${var.aws_region}.dynamodb"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = concat(aws_route_table.private[*].id, [aws_route_table.endpoint.id])

  tags = {
    Name = "${local.name_prefix}-dynamodb-endpoint"
  }
}

# Interface endpoints for AWS services
locals {
  interface_endpoints = {
    bedrock = {
      service_name = "bedrock-runtime"
      description  = "Amazon Bedrock runtime endpoint"
    }
    sagemaker_runtime = {
      service_name = "sagemaker.runtime"
      description  = "SageMaker runtime endpoint"
    }
    sagemaker_api = {
      service_name = "sagemaker.api"
      description  = "SageMaker API endpoint"
    }
    logs = {
      service_name = "logs"
      description  = "CloudWatch Logs endpoint"
    }
    monitoring = {
      service_name = "monitoring"
      description  = "CloudWatch Monitoring endpoint"
    }
    secretsmanager = {
      service_name = "secretsmanager"
      description  = "Secrets Manager endpoint"
    }
    kms = {
      service_name = "kms"
      description  = "KMS endpoint"
    }
    ecr_api = {
      service_name = "ecr.api"
      description  = "ECR API endpoint"
    }
    ecr_dkr = {
      service_name = "ecr.dkr"
      description  = "ECR Docker endpoint"
    }
  }
}

resource "aws_vpc_endpoint" "interface" {
  for_each = local.interface_endpoints

  vpc_id              = aws_vpc.main.id
  service_name        = "com.amazonaws.${var.aws_region}.${each.value.service_name}"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = aws_subnet.endpoint[*].id
  security_group_ids  = [aws_security_group.vpc_endpoints.id]
  private_dns_enabled = true

  tags = {
    Name        = "${local.name_prefix}-${each.key}-endpoint"
    Description = each.value.description
  }
}
