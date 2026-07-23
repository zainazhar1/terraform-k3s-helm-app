output "node_public_ip" {
  description = "Public IP of the k3s node."
  value       = aws_instance.k3s.public_ip
}

output "node_public_dns" {
  value = aws_instance.k3s.public_dns
}

output "ssh_command" {
  description = "Run this to SSH into the node."
  value       = "ssh -i <path-to-your-key.pem> ec2-user@${aws_instance.k3s.public_ip}"
}

output "fetch_kubeconfig_command" {
  description = "Run this to copy the cluster's kubeconfig to your own machine (see SETUP.md for the full flow, including editing the server address)."
  value       = "scp -i <path-to-your-key.pem> ec2-user@${aws_instance.k3s.public_ip}:/etc/rancher/k3s/k3s.yaml ./k3s.yaml"
}

output "app_url" {
  description = "Once you've helm-installed podinfo (see SETUP.md), open this in a browser."
  value       = "http://${aws_instance.k3s.public_ip}"
}
