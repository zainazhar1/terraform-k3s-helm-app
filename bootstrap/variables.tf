variable "aws_region" {
  description = "AWS region to create the state bucket + lock table in."
  type        = string
  default     = "eu-west-2"
}

variable "bucket_name" {
  description = <<-EOT
    Globally-unique S3 bucket name. If you already have one from
    project 1, you don't need this module at all — just reuse that
    bucket name in infra/backend.tf with a different `key`.
  EOT
  type = string
}

variable "dynamodb_table_name" {
  description = "Name of the DynamoDB table used for Terraform state locking."
  type        = string
  default     = "terraform-locks"
}

variable "project_name" {
  description = "Tag value used to identify resources belonging to this project."
  type        = string
  default     = "k3s-helm-app"
}
