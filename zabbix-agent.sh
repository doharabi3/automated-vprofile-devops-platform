
#!/bin/bash
set -euo pipefail

# ==========================================================
# Zabbix Agent 2 - Passive Checks
# Supported OS:
#   - CentOS Stream 9 / RHEL 9 compatible
#   - Ubuntu 22.04
#
# Zabbix Server: 192.168.56.10
# Agent Port:    10050
# ==========================================================

ZABBIX_SERVER="192.168.56.10"
ZABBIX_VERSION="7.0"
AGENT_CONFIG="/etc/zabbix/zabbix_agent2.conf"

AGENT_HOSTNAME="${1:-}"

if [[ -z "$AGENT_HOSTNAME" ]]; then
    echo "ERROR: Hostname argument is required."
    echo "Usage: $0 <hostname>"
    exit 1
fi

source /etc/os-release

OS_ID="${ID:-}"
OS_ID_LIKE="${ID_LIKE:-}"

echo "Installing Zabbix Agent 2 for ${AGENT_HOSTNAME}..."

# ----------------------------------------------------------
# Ubuntu 22.04
# ----------------------------------------------------------

if [[ "$OS_ID" == "ubuntu" ]]; then

    if [[ "${VERSION_ID:-}" != "22.04" ]]; then
        echo "ERROR: This script supports Ubuntu 22.04 only."
        exit 1
    fi

    apt-get update
    apt-get install -y wget ca-certificates

    if ! dpkg -s zabbix-release >/dev/null 2>&1; then
        cd /tmp

        wget -q \
          "https://repo.zabbix.com/zabbix/7.0/ubuntu/pool/main/z/zabbix-release/zabbix-release_latest_7.0+ubuntu22.04_all.deb"

        dpkg -i zabbix-release_latest_7.0+ubuntu22.04_all.deb
        rm -f zabbix-release_latest_7.0+ubuntu22.04_all.deb
    fi

    apt-get update
    DEBIAN_FRONTEND=noninteractive apt-get install -y zabbix-agent2

# ----------------------------------------------------------
# CentOS Stream 9 / RHEL 9 compatible
# ----------------------------------------------------------

elif [[ "$OS_ID" == "centos" || "$OS_ID_LIKE" == *"rhel"* ]]; then

    if [[ "${VERSION_ID%%.*}" != "9" ]]; then
        echo "ERROR: This script supports EL 9 only."
        exit 1
    fi

    if ! rpm -q zabbix-release >/dev/null 2>&1; then
        rpm -Uvh \
          "https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/rhel/9/x86_64/zabbix-release-latest.el9.noarch.rpm"
    fi

    dnf clean all
    dnf makecache
    dnf install -y zabbix-agent2

else
    echo "ERROR: Unsupported operating system: ${PRETTY_NAME:-unknown}"
    exit 1
fi

# ----------------------------------------------------------
# Verify installation
# ----------------------------------------------------------

if [[ ! -f "$AGENT_CONFIG" ]]; then
    echo "ERROR: Agent configuration file not found."
    exit 1
fi

# ----------------------------------------------------------
# Configure Passive Checks only
# ----------------------------------------------------------

# Remove existing Server, ServerActive and Hostname settings
sed -i -E \
'/^[[:space:]]*#?[[:space:]]*Server=/d;
 /^[[:space:]]*#?[[:space:]]*ServerActive=/d;
 /^[[:space:]]*#?[[:space:]]*Hostname=/d' \
"$AGENT_CONFIG"

cat >> "$AGENT_CONFIG" <<EOF

# Custom Zabbix Passive Checks Configuration
Server=${ZABBIX_SERVER}
ServerActive=
Hostname=${AGENT_HOSTNAME}
ListenPort=10050
EOF

# Validate configuration
grep -q "^Server=${ZABBIX_SERVER}$" "$AGENT_CONFIG"
grep -q "^ServerActive=$" "$AGENT_CONFIG"
grep -q "^Hostname=${AGENT_HOSTNAME}$" "$AGENT_CONFIG"
grep -q "^ListenPort=10050$" "$AGENT_CONFIG"

# ----------------------------------------------------------
# Firewall configuration
# Open port 10050 only if the host firewall is active
# ----------------------------------------------------------

if [[ "$OS_ID" == "ubuntu" ]]; then

    if command -v ufw >/dev/null 2>&1 &&
       ufw status | grep -q "Status: active"; then

        ufw allow 10050/tcp
    fi

else

    if command -v firewall-cmd >/dev/null 2>&1 &&
       systemctl is-active --quiet firewalld; then

        firewall-cmd --permanent --add-port=10050/tcp
        firewall-cmd --reload
    fi

fi

# ----------------------------------------------------------
# Enable and restart Agent 2
# ----------------------------------------------------------

systemctl enable zabbix-agent2
systemctl restart zabbix-agent2

if systemctl is-active --quiet zabbix-agent2; then
    echo "============================================"
    echo "Zabbix Agent 2 Installed Successfully"
    echo "Hostname: ${AGENT_HOSTNAME}"
    echo "Mode: Passive Checks"
    echo "Zabbix Server: ${ZABBIX_SERVER}"
    echo "Listening Port: 10050"
    echo "============================================"
else
    echo "ERROR: Zabbix Agent 2 failed to start."
    systemctl status zabbix-agent2 --no-pager
    exit 1
fi
