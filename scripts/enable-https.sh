#!/usr/bin/env bash
# Run ON THE SERVER (after provision-server.sh): moves the site from http://IP to https://DOMAIN.
#   DOMAIN=sidikovsd.ru EMAIL=you@example.com bash scripts/enable-https.sh
# - checks that the domain's DNS A record points to this server (stops otherwise)
# - issues a free Let's Encrypt certificate via certbot (auto-renews), redirects HTTP -> HTTPS
# - points the site and the API at https://DOMAIN and rebuilds the frontend
# Safe to run again.
set -euo pipefail

APP_DIR="${APP_DIR:-/var/www/portfolio}"
DOMAIN="${DOMAIN:-sidikovsd.ru}"
EMAIL="${EMAIL:-}"
NGINX_SITE="${NGINX_SITE:-/etc/nginx/sites-available/portfolio}"

if [ -z "$EMAIL" ]; then
  echo "Set EMAIL (Let's Encrypt sends certificate expiry notices there):"
  echo "  DOMAIN=$DOMAIN EMAIL=you@example.com bash $0"
  exit 1
fi

echo "==> checking DNS for $DOMAIN"
SERVER_IP=$(curl -4 -fsS https://api.ipify.org || hostname -I | awk '{print $1}')
resolve() { getent ahostsv4 "$1" | awk 'NR==1 {print $1}'; }

DOMAINS=()
for name in "$DOMAIN" "www.$DOMAIN"; do
  ip=$(resolve "$name" || true)
  if [ "$ip" = "$SERVER_IP" ]; then
    DOMAINS+=("$name")
    echo "    $name -> $ip (this server)"
  else
    echo "    $name -> ${ip:-no A record} (this server is $SERVER_IP)"
  fi
done

if [[ ! " ${DOMAINS[*]-} " == *" $DOMAIN "* ]]; then
  echo
  echo "$DOMAIN does not point to this server yet."
  echo "At your domain registrar set DNS records:  A  @  $SERVER_IP   and   A  www  $SERVER_IP"
  echo "Wait until they apply (usually 15 min to a few hours) and run this script again."
  exit 1
fi

echo "==> certbot"
export DEBIAN_FRONTEND=noninteractive
apt-get install -y certbot python3-certbot-nginx

echo "==> nginx server_name: ${DOMAINS[*]}"
sed -i -E "s|^(\s*)server_name .*;|\1server_name ${DOMAINS[*]};|" "$NGINX_SITE"
nginx -t
systemctl reload nginx

CERT_ARGS=()
for name in "${DOMAINS[@]}"; do CERT_ARGS+=(-d "$name"); done
certbot --nginx "${CERT_ARGS[@]}" --non-interactive --agree-tos -m "$EMAIL" --redirect --keep-until-expiring

echo "==> pointing the site and API at https://$DOMAIN"
ORIGINS=""
for name in "${DOMAINS[@]}"; do ORIGINS+="https://$name,"; done
ORIGINS+="http://localhost:3000"
ENV_FILE="$APP_DIR/backend/.env"
if grep -q '^CORS_ORIGINS=' "$ENV_FILE"; then
  sed -i "s|^CORS_ORIGINS=.*|CORS_ORIGINS=$ORIGINS|" "$ENV_FILE"
else
  echo "CORS_ORIGINS=$ORIGINS" >> "$ENV_FILE"
fi
echo "NEXT_PUBLIC_API_URL=https://$DOMAIN" > "$APP_DIR/frontend/.env.production"

cd "$APP_DIR/frontend"
npm run build
systemctl restart portfolio-api portfolio-web

echo
echo "Done: https://$DOMAIN  (admin: https://$DOMAIN/admin)"
echo "Certificate renews automatically (systemctl list-timers | grep certbot)."
