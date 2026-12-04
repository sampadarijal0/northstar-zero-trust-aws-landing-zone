terraform {
  required_version = ">= 1.6.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.25"
    }
  }

  # Remote state: S3 with native lockfile, SSE-KMS, in the management account.
  # Configure with: tofu init -backend-config=backend.hcl   (see backend.hcl.example)
  backend "s3" {}
}
