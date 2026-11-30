#!/usr/bin/env bash
# Deploy the static portfolio to a fresh Ubuntu/Debian or RHEL-family server.
# Usage (as root):
#   bash deploy.sh /tmp/personal-site-static.tar.gz
set -euo pipefail

SITE_DIR="${SITE_DIR:-/var/www/personal-site}"
TARBALL="${1:-/tmp/personal-site-static.tar.gz}"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Please run as root (sudo bash deploy.sh ...)" >&2
  exit 1
fi

if [[ ! -f "${TARBALL}" ]]; then
  echo "Tarball not found: ${TARBALL}" >&2
  exit 1
fi

if command -v apt-get >/dev/null 2>&1; then
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -y
  apt-get install -y nginx
  CONF_DIR="/etc/nginx/sites-available"
  ENABLED_DIR="/etc/nginx/sites-enabled"
  mkdir -p "${CONF_DIR}" "${ENABLED_DIR}"
  CONF_FILE="${CONF_DIR}/personal-site"
elif command -v dnf >/dev/null 2>&1; then
  dnf install -y nginx
  CONF_DIR="/etc/nginx/conf.d"
  CONF_FILE="${CONF_DIR}/personal-site.conf"
else
  echo "Unsupported package manager. Install Nginx manually." >&2
  exit 1
fi

mkdir -p "${SITE_DIR}"
find "${SITE_DIR}" -mindepth 1 -maxdepth 1 -exec rm -rf {} +
tar -xzf "${TARBALL}" -C "${SITE_DIR}"
chown -R www-data:www-data "${SITE_DIR}" 2>/dev/null || chown -R nginx:nginx "${SITE_DIR}"
find "${SITE_DIR}" -type d -exec chmod 755 {} +
find "${SITE_DIR}" -type f -exec chmod 644 {} +

cat > "${CONF_FILE}" <<'NGINX'
server {
    listen 80;
    listen [::]:80;
    server_name _;

    root /var/www/personal-site;
    index index.html;
    charset utf-8;

    error_page 404 /404.html;
    location = /404.html {
        internal;
    }

    location / {
        try_files $uri $uri/ =404;
    }

    location ~* \.(css|js|png|jpe?g|svg|webp|pdf|ico|webmanifest)$ {
        expires 7d;
        add_header Cache-Control "public, max-age=604800, immutable";
        try_files $uri =404;
    }

    add_header X-Content-Type-Options "nosniff" always;
    add_header Referrer-Policy "strict-origin-when-cross-origin" always;

    gzip on;
    gzip_types text/plain text/css application/javascript application/json image/svg+xml;
    gzip_min_length 1024;
}
NGINX

if [[ -n "${ENABLED_DIR:-}" ]]; then
  ln -sfn "${CONF_FILE}" "${ENABLED_DIR}/personal-site"
  rm -f "${ENABLED_DIR}/default"
fi

nginx -t
systemctl enable nginx
systemctl reload nginx

echo "Deployed to ${SITE_DIR}"
echo "Open http://<server-public-ip>/"
