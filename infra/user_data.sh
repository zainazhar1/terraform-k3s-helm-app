#!/bin/bash
# Installs k3s -- a lightweight, single-binary Kubernetes distribution
# -- in "server" mode, which means this one instance acts as both the
# control plane AND a worker node. Fine for a learning/demo cluster;
# a production cluster would separate those roles across machines.
set -euxo pipefail

# k3s generates a TLS certificate for its API server at install time,
# and by default that certificate is only valid for the instance's
# private IP, 127.0.0.1, and a couple of internal DNS names -- NOT
# whatever public IP you'll actually be connecting to it from over
# the internet. Without fixing this, kubectl/helm from your own
# laptop would fail with a TLS error like "certificate is valid for
# 10.1.1.x, 127.0.0.1, not 3.8.x.x".
#
# --tls-san tells k3s "also consider this IP valid" at cert-generation
# time, so we fetch the instance's own public IP first (via IMDSv2,
# same pattern as project 1) and pass it in.
TOKEN=$(curl -sX PUT "http://169.254.169.254/latest/api/token" \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")
PUBLIC_IP=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" \
  http://169.254.169.254/latest/meta-data/public-ipv4)

curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="server \
  --tls-san ${PUBLIC_IP} \
  --write-kubeconfig-mode 644" sh -

# --write-kubeconfig-mode 644 makes /etc/rancher/k3s/k3s.yaml
# world-readable on this box, so you can copy it off over SSH without
# needing sudo. That's a reasonable simplification for a single-user
# learning instance -- on a shared or production box you would NOT
# do this, since that file is effectively the admin password for the
# whole cluster.
