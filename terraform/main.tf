# Providers required for this practice
terraform {
  required_version = ">= 1.3.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"   #constraint 
    }
  }
}

provider "aws" {
  region = var.aws_region

  # a tag to every resource so it is easier to find them in the console
  default_tags {
    tags = {
      Project     = var.project_tag
      Environment = "dev"
      ManagedBy   = "terraform"
    }
  }
}
