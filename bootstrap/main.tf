############################################################
# BOOTSTRAP MODULE (optional — read this before running it)
#
# If you already ran the bootstrap module from project 1
# (terraform-vpc-ec2-webapp), you almost certainly do NOT need this
# one. One S3 bucket + one DynamoDB table can safely hold the state
# for many separate projects — each project just needs its own `key`
# (a path within the bucket) in its backend.tf. That's the more
# realistic pattern anyway: a real team has one remote-state backend
# shared across many Terraform projects, not one bucket per project.
#
# This copy exists so this repo is self-contained if someone (a
# reviewer, an interviewer, future-you on a different machine) clones
# it on its own without project 1 already set up. See the root
# README for the "reuse vs create your own" decision.
############################################################

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

resource "aws_s3_bucket" "terraform_state" {
  bucket = var.bucket_name

  lifecycle {
    prevent_destroy = true
  }

  tags = {
    Project   = var.project_name
    Purpose   = "terraform-remote-state"
    ManagedBy = "terraform"
  }
}

resource "aws_s3_bucket_versioning" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_dynamodb_table" "terraform_locks" {
  name         = var.dynamodb_table_name
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "LockID"

  attribute {
    name = "LockID"
    type = "S"
  }

  tags = {
    Project   = var.project_name
    Purpose   = "terraform-state-locking"
    ManagedBy = "terraform"
  }
}
