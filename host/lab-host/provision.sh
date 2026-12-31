#!/usr/bin/env bash
# Provisionnement de lab-host : Docker, containerlab, kind, kubectl, Helm,
# Terraform, Ansible. Idempotent : relancer ne casse rien.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

apt-get update -y
apt-get install -y ca-certificates curl gnupg git jq make unzip pipx

# --- Docker Engine (dépôt officiel) ---
if ! command -v docker >/dev/null; then
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
  chmod a+r /etc/apt/keyrings/docker.asc
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
    > /etc/apt/sources.list.d/docker.list
  apt-get update -y
  apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
fi
usermod -aG docker vagrant

# --- containerlab (script officiel) ---
command -v containerlab >/dev/null || bash -c "$(curl -sL https://get.containerlab.dev)"

# --- kind + kubectl + Helm ---
if ! command -v kind >/dev/null; then
  curl -fsSL -o /usr/local/bin/kind "https://kind.sigs.k8s.io/dl/latest/kind-linux-amd64"
  chmod +x /usr/local/bin/kind
fi
if ! command -v kubectl >/dev/null; then
  KVER="$(curl -fsSL https://dl.k8s.io/release/stable.txt)"
  curl -fsSL -o /usr/local/bin/kubectl "https://dl.k8s.io/release/${KVER}/bin/linux/amd64/kubectl"
  chmod +x /usr/local/bin/kubectl
fi
command -v helm >/dev/null || curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

# --- Terraform (dépôt HashiCorp) ---
if ! command -v terraform >/dev/null; then
  curl -fsSL https://apt.releases.hashicorp.com/gpg | gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
  echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(. /etc/os-release && echo "$VERSION_CODENAME") main" \
    > /etc/apt/sources.list.d/hashicorp.list
  apt-get update -y
  apt-get install -y terraform
fi

# --- Ansible (pipx, pour l'utilisateur vagrant) ---
sudo -u vagrant bash -lc 'command -v ansible >/dev/null || pipx install --include-deps ansible'

# --- Arborescence des labs ---
sudo -u vagrant mkdir -p /home/vagrant/labs/_host /home/vagrant/images

echo "=== Versions installées ==="
docker --version; containerlab version; kind --version; kubectl version --client
helm version --short; terraform --version | head -1
sudo -u vagrant bash -lc 'ansible --version | head -1'
ls /dev/kvm 2>/dev/null && echo "KVM disponible (vrnetlab possible)" || echo "Pas de /dev/kvm (vrnetlab indisponible, le reste fonctionne)"
