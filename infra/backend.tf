############################################################
# REMOTE BACKEND CONFIG
#
# Same S3 + DynamoDB pattern as project 1. If you already have a
# bucket/table from that project, reuse them here — just give this
# project its own `key` (the path within the bucket) so the two
# projects' state files don't collide.
#
# Backend blocks can't reference variables, so these have to be
# literal strings — fill in the CHANGE-ME values below.
############################################################

terraform {
  backend "s3" {
    bucket         = "zain-tfstate-vpc-ec2-webapp-2026"   # bootstrap output: state_bucket_name
    key            = "vpc-ec2-webapp/terraform.tfstate" # path *within* the bucket -- lets one bucket hold state for many projects
    region         = "eu-west-2"               # bootstrap output: aws_region
    dynamodb_table = "terraform-locks"       # bootstrap output: dynamodb_table_name
    encrypt        = true
  }
}