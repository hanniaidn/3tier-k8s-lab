# Providers required for this practice
terraform {
  required_version = ">= 1.3.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"   #constraint 
    }
   
    http = {  #lets Terraform fetch files from URLs
    # used to download the official ALB controller IAM policy from AWS's GitHub
      source  = "hashicorp/http"
      version = "~> 3.0"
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
