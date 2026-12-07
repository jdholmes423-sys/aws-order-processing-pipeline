terraform {

  # Require Terraform version 1.13.0 or newer.
  required_version = ">= 1.13.0"

  # Declare the providers required by this project.
  required_providers {

    # AWS provider provisions and manages AWS resources.
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }

    # Archive provider packages Python source code
    # into ZIP files for Lambda deployment.
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.0"
    }
  }
}
