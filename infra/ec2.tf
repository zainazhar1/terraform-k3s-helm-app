############################################################
# EC2 INSTANCE running k3s
############################################################

data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_instance" "k3s" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.k3s.id]
  key_name               = var.key_name

  user_data                   = file("${path.module}/user_data.sh")
  user_data_replace_on_change = true

  metadata_options {
    http_tokens = "required" # IMDSv2 only -- same reasoning as project 1
  }

  # k3s + its default components (containerd, CoreDNS, Traefik,
  # ServiceLB, local-path-provisioner) want a bit more disk than the
  # default 8GB Amazon Linux root volume comfortably offers once you
  # start pulling container images on top of that.
  root_block_device {
    volume_type = "gp3"
  }

  tags = {
    Name = "${var.project_name}-node"
  }
}
