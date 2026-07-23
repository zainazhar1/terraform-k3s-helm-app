############################################################
# SECURITY GROUP
#
# Three inbound rules, each opened for a different reason:
#   22   (SSH)            -- restricted to you.    Same reasoning as project 1.
#   6443 (Kubernetes API) -- restricted to you.     This is the door
#        kubectl/helm on your own laptop talk through to control the
#        cluster. If this were open to the world, anyone who guessed
#        or stole your kubeconfig could run anything on your cluster
#        -- it is at least as sensitive as SSH, arguably more so.
#   80   (HTTP)           -- open to everyone.      This is the actual
#        demo app (podinfo) we deploy in the SETUP.md steps, exposed
#        via k3s's built-in "ServiceLB" load balancer. Being open to
#        the world is the whole point -- it's a public demo page.
############################################################

resource "aws_security_group" "k3s" {
  name        = "${var.project_name}-sg"
  description = "SSH and Kubernetes API restricted to the operator IP, HTTP open for the demo app"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "ssh" {
  security_group_id = aws_security_group.k3s.id
  description       = "SSH restricted to the operator IP"
  cidr_ipv4         = var.allowed_admin_cidr
  from_port         = 22
  to_port            = 22
  ip_protocol        = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "k8s_api" {
  security_group_id = aws_security_group.k3s.id
  description       = "Kubernetes API (kubectl/helm) restricted to the operator IP"
  cidr_ipv4         = var.allowed_admin_cidr
  from_port         = 6443
  to_port            = 6443
  ip_protocol        = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "http" {
  security_group_id = aws_security_group.k3s.id
  description       = "HTTP for the demo app, open to anyone"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port            = 80
  ip_protocol        = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "all_outbound" {
  security_group_id = aws_security_group.k3s.id
  description       = "Allow all outbound traffic (k3s install script, container image pulls)"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol        = "-1"
}
