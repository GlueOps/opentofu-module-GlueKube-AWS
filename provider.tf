terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.75.0"
    }
    autoglue = {
      source  = "registry.terraform.io/GlueOps/autoglue"
      version = "0.10.12"
    }
  }
}

provider "aws" {
  region = var.provider_credentials.region
  assume_role {
    role_arn     = var.provider_credentials.iam_role_to_assume
    external_id  = var.provider_credentials.iam_role_external_id
    session_name = "glueops-opentofu"
  }
}

provider "autoglue" {
  base_url   = var.autoglue.credentials.base_url
  org_key    = var.autoglue.credentials.autoglue_key
  org_secret = var.autoglue.credentials.autoglue_org_secret
}
