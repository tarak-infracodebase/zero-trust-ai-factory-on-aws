#==========================================
# CONFIGURATION: Terraform & Provider Versions
# Defines required Terraform and provider versions
#==========================================

terraform {
  required_version = ">= 1.9.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.31"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}
