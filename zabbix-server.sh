
#!/bin/bash
set -euo pipefail

# ==========================================================
# Zabbix Server 7.0 Installation
# OS       : CentOS Stream 9
# Hostname : zbx01
# IP       : 192.168.56.10
# Database : MariaDB
# Frontend : Apache + PHP-FPM
# Monitoring: Passive Checks
# ==========================================================

ZABBIX_VERSION="7.0"
ZABBIX_DB="zabbix"
ZABBIX_USER="zabbix"

SERVER_CONFIG="/etc/zabbix/zabbix_server.conf"
AGENT_CONFIG="/etc/zabbix/zabbix_agent2.conf"
PHP_CONFIG="/etc/php-fpm.d/zabbix.conf"
DB_PASSWORD_FILE="/root/.zabbix_db_password"

echo "=========================================="
echo " Starting Zabbix Server Installation"
echo "=========================================="

# 1. Basic Configuration

hostnamectl set-hostname zbx01
timedatectl set-timezone Africa/Cairo

# 2. Install Official Zabbix Repository

if ! rpm -q zabbix-release >/dev/null 2>&1; then
    rpm -Uvh \
      "https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/rhel/9/x86_64/zabbix-release-latest.el9.noarch.rpm"
fi

dnf clean all
dnf makecache

# 3. Install Required Packages

dnf install -y \
    mariadb-server \
    zabbix-server-mysql \
    zabbix-web-mysql \
    zabbix-apache-conf \
    zabbix-sql-scripts \
    zabbix-selinux-policy \
    zabbix-agent2 \
    firewalld \
    openssl \
    policycoreutils-python-utils

# 4. Start MariaDB

systemctl enable --now mariadb

# 5. Generate and Preserve Database Password

if [[ ! -f "$DB_PASSWORD_FILE" ]]; then
    umask 077
    openssl rand -hex 24 > "$DB_PASSWORD_FILE"
fi

chmod 600 "$DB_PASSWORD_FILE"
DB_PASSWORD=$(cat "$DB_PASSWORD_FILE")

if [[ -z "$DB_PASSWORD" ]]; then
    echo "ERROR: Database password file is empty."
    exit 1
fi

# 6. Create Zabbix Database and User

mysql -uroot <<SQL
CREATE DATABASE IF NOT EXISTS ${ZABBIX_DB}
CHARACTER SET utf8mb4
COLLATE utf8mb4_bin;

CREATE USER IF NOT EXISTS '${ZABBIX_USER}'@'localhost'
IDENTIFIED BY '${DB_PASSWORD}';

ALTER USER '${ZABBIX_USER}'@'localhost'
IDENTIFIED BY '${DB_PASSWORD}';

GRANT ALL PRIVILEGES ON ${ZABBIX_DB}.*
TO '${ZABBIX_USER}'@'localhost';

FLUSH PRIVILEGES;
SQL

# 7. Import Zabbix Database Schema (Only Once)

DB_VERSION_EXISTS=$(mysql -uroot -Nse \
    "SHOW TABLES FROM ${ZABBIX_DB} LIKE 'dbversion';")

if [[ -z "$DB_VERSION_EXISTS" ]]; then

    TABLE_COUNT=$(mysql -uroot -Nse \
        "SELECT COUNT(*) FROM information_schema.tables
         WHERE table_schema='${ZABBIX_DB}';")

    if [[ "$TABLE_COUNT" -ne 0 ]]; then
        echo "ERROR: Database contains incomplete tables."
        echo "Please inspect the Zabbix database before continuing."
        exit 1
    fi

    echo "Importing Zabbix database schema..."

    mysql -uroot -e \
        "SET GLOBAL log_bin_trust_function_creators = 1;"

    if ! zcat /usr/share/zabbix-sql-scripts/mysql/server.sql.gz \
        | MYSQL_PWD="$DB_PASSWORD" mysql \
            --default-character-set=utf8mb4 \
            -u"$ZABBIX_USER" "$ZABBIX_DB"; then

        mysql -uroot -e \
            "SET GLOBAL log_bin_trust_function_creators = 0;" || true

        echo "ERROR: Zabbix database schema import failed."
        exit 1
    fi

    mysql -uroot -e \
        "SET GLOBAL log_bin_trust_function_creators = 0;"

    echo "Database schema imported successfully."

else
    echo "Zabbix database schema already exists. Skipping import."
fi

# 8. Configure Zabbix Server Database Password

if grep -qE '^[[:space:]]*#?[[:space:]]*DBPassword=' "$SERVER_CONFIG"; then
    sed -i -E \
        "s|^[[:space:]]*#?[[:space:]]*DBPassword=.*|DBPassword=${DB_PASSWORD}|" \
        "$SERVER_CONFIG"
else
    echo "DBPassword=${DB_PASSWORD}" >> "$SERVER_CONFIG"
fi

# 9. Configure Local Zabbix Agent 2 (Passive Checks Only)

sed -i -E \
'/^[[:space:]]*#?[[:space:]]*Server=/d;
 /^[[:space:]]*#?[[:space:]]*ServerActive=/d;
 /^[[:space:]]*#?[[:space:]]*Hostname=/d;
 /^[[:space:]]*#?[[:space:]]*ListenPort=/d;
 /^[[:space:]]*#?[[:space:]]*ListenIP=/d' \
"$AGENT_CONFIG"

cat >> "$AGENT_CONFIG" <<EOF

# Custom Zabbix Passive Checks Configuration
Server=127.0.0.1
ServerActive=
Hostname=zbx01
ListenPort=10050
ListenIP=0.0.0.0
EOF

# Validate Agent configuration

grep -q "^Server=127.0.0.1$" "$AGENT_CONFIG"
grep -q "^ServerActive=$" "$AGENT_CONFIG"
grep -q "^Hostname=zbx01$" "$AGENT_CONFIG"
grep -q "^ListenPort=10050$" "$AGENT_CONFIG"

# 10. Configure PHP Timezone

if [[ -f "$PHP_CONFIG" ]]; then
    sed -i -E \
        's|^[;[:space:]]*php_value\[date.timezone\].*|php_value[date.timezone] = Africa/Cairo|' \
        "$PHP_CONFIG"
else
    echo "ERROR: Zabbix PHP-FPM configuration file not found."
    exit 1
fi

# 11. Configure SELinux

if command -v getenforce >/dev/null 2>&1 &&
   [[ "$(getenforce)" != "Disabled" ]]; then

    setsebool -P httpd_can_connect_zabbix on
fi

# 12. Configure Firewall

systemctl enable --now firewalld

firewall-cmd --permanent --add-service=http
firewall-cmd --permanent --add-port=10051/tcp
firewall-cmd --permanent --add-port=10050/tcp
firewall-cmd --reload

# 13. Enable and Start Services

systemctl enable --now zabbix-server
systemctl enable --now zabbix-agent2
systemctl enable --now php-fpm
systemctl enable --now httpd

# 14. Verify Services and Agent Listener

echo "=========================================="
echo " Verifying Zabbix Services"
echo "=========================================="

for service in mariadb zabbix-server zabbix-agent2 php-fpm httpd; do
    if systemctl is-active --quiet "$service"; then
        echo "$service: ACTIVE"
    else
        echo "ERROR: $service is not active."
        systemctl status "$service" --no-pager
        exit 1
    fi
done

if ! ss -lnt | grep -q ':10050'; then
    echo "ERROR: Zabbix Agent is not listening on port 10050."
    exit 1
fi

echo ""
echo "=========================================="
echo " Zabbix Installation Completed"
echo "=========================================="

echo "Monitoring Mode : Passive Checks"
echo "Agent Hostname   : zbx01"
echo "Agent Server     : 127.0.0.1"
echo "Agent Port       : 10050"
echo "Zabbix URL       : http://192.168.56.10/zabbix"
echo "Username         : Admin"
echo "Password         : zabbix"
echo ""
echo "Database password saved at:"
echo "$DB_PASSWORD_FILE"
echo "=========================================="
