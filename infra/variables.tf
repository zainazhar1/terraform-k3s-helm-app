variable "aws_region" {
  description = "AWS region to deploy into. Must match the region used for the backend."
  type        = string
  default     = "eu-west-2"
}

variable "project_name" {
  description = "Short name used in resource names and tags."
  type        = string
  default     = "k3s-helm-app"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
  default     = "10.1.0.0/16" # different range from project 1's 10.0.0.0/16 -- harmless either way since they're unconnected VPCs, but avoids any confusion if you ever did want to peer them
}

variable "public_subnet_cidr" {
  description = <<-EOT
    A single public subnet is enough here. Project 1 already covers
    multi-AZ subnetting and public/private routing in depth -- this
    project is deliberately lean on networking so the focus stays on
    Kubernetes/Helm, which is the actual point of it.
  EOT
  type    = string
  default = "10.1.1.0/24"
}

variable "availability_zone" {
  description = "AZ for the single subnet/instance."
  type        = string
  default     = "eu-west-2a"
}

variable "allowed_admin_cidr" {
  description = <<-EOT
    CIDR allowed to SSH (22) and reach the Kubernetes API (6443) --
    i.e. your own IP, e.g. "203.0.113.7/32". Deliberately no default:
    the Kubernetes API must not be left open to the whole internet,
    since anyone who can reach it and steal/guess credentials could
    control the entire cluster.
  EOT
  type = string
}

variable "instance_type" {
  description = <<-EOT
    k3s (and the workload we deploy onto it) needs more headroom than
    the free-tier t2.micro/t3.micro (1GB RAM) comfortably offers.
    t3.small (2GB) is a safer default and still cheap -- see the
    README's cost section for exact numbers. This is NOT free-tier
    eligible, unlike project 1's instance.
  EOT
  type    = string
  default = "t3.small"
}

variable "key_name" {
  description = "Name of an existing EC2 key pair for SSH access."
  type        = string
}
