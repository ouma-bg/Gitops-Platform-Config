# Kubernetes on AWS within the AWS Academy sandbox limits:
#   - no EKS, no IAM role creation, t3.small at most
#   => k3s on EC2: 1 server + N agents, in a dedicated VPC.
# Nodes are administered through SSM Session Manager (LabInstanceProfile).
# No public ingress, SSH or EIP. Keep a localhost SSM API tunnel open.

locals {
  server_ip = "10.20.1.10"
}

# Amazon Linux 2023, resolved through the public SSM parameter
data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

data "aws_availability_zones" "available" {
  state = "available"
}

# ---------------------------------------------------------------- network
resource "aws_vpc" "this" {
  cidr_block           = "10.20.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true
  tags                 = { Name = var.cluster_name }
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id
  tags   = { Name = var.cluster_name }
}

# One public subnet: nodes need outbound internet (images, SSM) and no NAT
# Gateway avoids NAT hourly charges; public IPv4 addresses are billed. Inbound traffic is closed by the security group.
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.this.id
  cidr_block              = "10.20.1.0/24"
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true
  tags                    = { Name = "${var.cluster_name}-public" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }

  tags = { Name = "${var.cluster_name}-public" }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource "aws_security_group" "nodes" {
  name        = "${var.cluster_name}-nodes"
  description = "k3s internal traffic only; administration through SSM"
  vpc_id      = aws_vpc.this.id

  ingress {
    description = "Kubernetes API between nodes"
    from_port   = 6443
    to_port     = 6443
    protocol    = "tcp"
    self        = true
  }

  ingress {
    description = "Flannel VXLAN between nodes"
    from_port   = 8472
    to_port     = 8472
    protocol    = "udp"
    self        = true
  }

  ingress {
    description = "Kubelet and metrics between nodes"
    from_port   = 10250
    to_port     = 10250
    protocol    = "tcp"
    self        = true
  }

  egress {
    description = "Images, packages, SSM"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.cluster_name}-nodes" }
}

resource "random_password" "k3s_token" {
  length  = 48
  special = false
}

# ---------------------------------------------------------------- nodes
locals {
  server_user_data = <<-EOT
    #!/bin/bash
    set -euo pipefail
    systemctl enable --now amazon-ssm-agent
    curl -sfL https://get.k3s.io | INSTALL_K3S_VERSION='${var.k3s_version}' K3S_TOKEN='${random_password.k3s_token.result}' sh -s - server \
      --node-ip ${local.server_ip} \
      --tls-san 127.0.0.1 \
      --disable traefik --disable servicelb \
      --secrets-encryption \
      --write-kubeconfig-mode 600
  EOT
  agent_user_data  = <<-EOT
    #!/bin/bash
    set -euo pipefail
    systemctl enable --now amazon-ssm-agent
    until curl --connect-timeout 5 -sfk https://${local.server_ip}:6443/ping >/dev/null; do sleep 5; done
    curl -sfL https://get.k3s.io | INSTALL_K3S_VERSION='${var.k3s_version}' K3S_TOKEN='${random_password.k3s_token.result}' \
      K3S_URL='https://${local.server_ip}:6443' sh -s - agent
  EOT
}

resource "aws_instance" "server" {
  ami                         = data.aws_ssm_parameter.al2023.value
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public.id
  private_ip                  = local.server_ip
  vpc_security_group_ids      = [aws_security_group.nodes.id]
  iam_instance_profile        = var.instance_profile
  user_data                   = local.server_user_data
  user_data_replace_on_change = true
  depends_on                  = [aws_route_table_association.public]

  credit_specification {
    cpu_credits = "standard"
  }

  metadata_options {
    http_put_response_hop_limit = 1
    http_tokens                 = "required" # IMDSv2 only
  }

  root_block_device {
    volume_size           = 20
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  tags = { Name = "${var.cluster_name}-server", Role = "k3s-server" }
}

resource "aws_instance" "agent" {
  count                       = var.agent_count
  ami                         = data.aws_ssm_parameter.al2023.value
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.nodes.id]
  iam_instance_profile        = var.instance_profile
  user_data                   = local.agent_user_data
  user_data_replace_on_change = true

  credit_specification {
    cpu_credits = "standard"
  }

  metadata_options {
    http_put_response_hop_limit = 1
    http_tokens                 = "required"
  }

  root_block_device {
    volume_size           = 20
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  tags = { Name = "${var.cluster_name}-agent-${count.index}", Role = "k3s-agent" }

  depends_on = [aws_instance.server]
}
