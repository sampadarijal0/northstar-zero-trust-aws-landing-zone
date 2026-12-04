# Each account is reached by assuming a role from the CI/CD identity
# (GitHub Actions OIDC -> management account pipeline role). No static keys.

locals {
  default_tags = {
    Company            = "Northstar Digital Financial Services"
    Project            = "zero-trust-landing-zone"
    Environment        = "prod"
    ManagedBy          = "terraform"
    DataClassification = "internal"
    CostCenter         = "CC-1000-PLATFORM"
  }
}

provider "aws" {
  alias  = "management"
  region = var.region
  default_tags { tags = local.default_tags }
}

provider "aws" {
  alias  = "management_us_east_1"
  region = "us-east-1"
  default_tags { tags = local.default_tags }
}

provider "aws" {
  alias  = "log_archive"
  region = var.region
  assume_role {
    role_arn     = "arn:aws:iam::${var.accounts.log_archive}:role/${var.deployment_role_name}"
    session_name = "northstar-lz-log-archive"
  }
  default_tags { tags = local.default_tags }
}

provider "aws" {
  alias  = "security"
  region = var.region
  assume_role {
    role_arn     = "arn:aws:iam::${var.accounts.security}:role/${var.deployment_role_name}"
    session_name = "northstar-lz-security"
  }
  default_tags { tags = local.default_tags }
}

provider "aws" {
  alias  = "network"
  region = var.region
  assume_role {
    role_arn     = "arn:aws:iam::${var.accounts.network}:role/${var.deployment_role_name}"
    session_name = "northstar-lz-network"
  }
  default_tags { tags = local.default_tags }
}

provider "aws" {
  alias  = "payments_prod"
  region = var.region
  assume_role {
    role_arn     = "arn:aws:iam::${var.accounts.payments_prod}:role/${var.deployment_role_name}"
    session_name = "northstar-lz-payments-prod"
  }
  default_tags { tags = local.default_tags }
}
