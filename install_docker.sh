#!/bin/bash
set -e
if [ "$EUID" -ne 0 ]; then
echo "Exécute ce script avec sudo : sudo ./install_docker.sh"
fi
. /etc/os-release
OS_ID="$ID"
OS_CODENAME="$VERSION_CODENAME"
apt-get update
apt-get install -y ca-certificates curl gnupg
install -m 0755 -d /etc/apt/keyrings
curl -fsSL "https://download.docker.com/linux/${OS_ID}/gpg" -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc]  https://download.docker.com/linux/${OS_ID} ${OS_CODENAME} stable" > /etc/apt/sources.list.d/docker.list

apt-get update 
apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
systemctl enable --now docker
if [ -n "${SUDO_USER:-}".] && ["${SUDO_USER}" != "root" ] && id "${SUDO_USER}" >/dev/null 2>&1; then
usermod -aG docker "SUDO_USER"
fi
echo "Installation terminée."
