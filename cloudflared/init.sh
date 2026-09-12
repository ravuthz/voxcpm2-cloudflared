#!/usr/bin/env bash

set -euo pipefail

# Usage:
#   ./init.sh <tunnel-name> <service> <domain>
#
# Example:
#   ./init.sh subtitler http://frontend:80 subtitler-demo.appkh.online
#   ./init.sh gradio http://gradio:7860 gradio-voxcmp.appkh.online
#   ./init.sh my-api http://localhost:8000 api.example.com

TUNNEL_NAME="${1:?Tunnel name required}"
SERVICE="${2:?Service required}"
DOMAIN="${3:?Domain required}"

if [[ -z "$TUNNEL_NAME" || -z "$SERVICE" || -z "$DOMAIN" ]]; then
    echo "Usage: $0 <tunnel-name> <service> <domain>"
    echo
    echo "Example:"
    echo "  $0 my-api http://localhost:8000 api.example.com"
    exit 1
fi

if ! command -v cloudflared >/dev/null 2>&1; then
    echo "Error: cloudflared is not installed."
    echo
    echo "Install with:"
    echo "  brew install cloudflared"
    exit 1
fi

CLOUDFLARED_DIR="$HOME/.cloudflared"
CONFIG_FILE="$CLOUDFLARED_DIR/${TUNNEL_NAME}.yml"

mkdir -p "$CLOUDFLARED_DIR"

echo
echo "======================================"
echo "Cloudflare Tunnel"
echo "======================================"
echo "Tunnel:  $TUNNEL_NAME"
echo "Service: $SERVICE"
echo "Domain:  $DOMAIN"
echo "======================================"
echo

# --------------------------------------------------
# Find existing tunnel
# --------------------------------------------------

echo "==> Checking existing tunnel..."

TUNNEL_ID="$(
    cloudflared tunnel list --output json 2>/dev/null \
        | python3 -c '
import json
import sys

try:
    tunnels = json.load(sys.stdin)
    name = sys.argv[1]

    for tunnel in tunnels:
        if tunnel.get("name") == name:
            print(tunnel["id"])
            break
except Exception:
    pass
' "$TUNNEL_NAME"
)"

# --------------------------------------------------
# Create tunnel if it does not exist
# --------------------------------------------------

if [[ -n "$TUNNEL_ID" ]]; then
    echo "==> Tunnel already exists"
    echo "    ID: $TUNNEL_ID"
else
    echo "==> Creating tunnel..."

    cloudflared tunnel create "$TUNNEL_NAME"

    TUNNEL_ID="$(
        cloudflared tunnel list --output json \
            | python3 -c '
import json
import sys

tunnels = json.load(sys.stdin)
name = sys.argv[1]

for tunnel in tunnels:
    if tunnel.get("name") == name:
        print(tunnel["id"])
        break
' "$TUNNEL_NAME"
    )"
fi

if [[ -z "$TUNNEL_ID" ]]; then
    echo
    echo "Error: Could not determine tunnel ID."
    exit 1
fi

# --------------------------------------------------
# Credentials
# --------------------------------------------------

CREDENTIALS_FILE="$CLOUDFLARED_DIR/${TUNNEL_ID}.json"

if [[ ! -f "$CREDENTIALS_FILE" ]]; then
    echo
    echo "Error: Tunnel credentials not found:"
    echo "  $CREDENTIALS_FILE"
    echo
    echo "Run:"
    echo "  cloudflared tunnel login"
    exit 1
fi

# --------------------------------------------------
# Generate config
# --------------------------------------------------

echo "==> Writing config..."
echo "    $CONFIG_FILE"

cat > "$CONFIG_FILE" <<EOF
tunnel: $TUNNEL_ID
credentials-file: $CREDENTIALS_FILE

ingress:
  - hostname: $DOMAIN
    service: $SERVICE

  - service: http_status:404
EOF

# --------------------------------------------------
# DNS
# --------------------------------------------------

echo "==> Creating DNS route..."

cloudflared tunnel route dns "$TUNNEL_NAME" "$DOMAIN"

# --------------------------------------------------
# Validate config
# --------------------------------------------------

echo "==> Validating configuration..."

cloudflared tunnel ingress validate \
    --config "$CONFIG_FILE"

# --------------------------------------------------
# Done
# --------------------------------------------------

echo
echo "======================================"
echo "Tunnel ready"
echo "======================================"
echo "Tunnel:      $TUNNEL_NAME"
echo "Tunnel ID:   $TUNNEL_ID"
echo "Domain:      https://$DOMAIN"
echo "Service:     $SERVICE"
echo "Config:      $CONFIG_FILE"
echo "Credentials: $CREDENTIALS_FILE"
echo "======================================"
echo

echo "==> Starting tunnel..."
echo

exec cloudflared tunnel \
    --config "$CONFIG_FILE" \
    run "$TUNNEL_NAME"