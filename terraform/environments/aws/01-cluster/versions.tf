terraform {
  required_version = ">= 1.7.0"

  # Local state contains secrets. Preserve it across lab sessions.
  backend "local" {
    path = "terraform.tfstate"
  }

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
    terraform = {
      source = "terraform.io/builtin/terraform"
    }
  }
}

provider "aws" {
  region              = var.region
  allowed_account_ids = [var.academy_account_id]

  default_tags {
    tags = {
      Project   = "gitops-platform"
      ManagedBy = "terraform"
      Phase     = "8-aws"
    }
  }
}
