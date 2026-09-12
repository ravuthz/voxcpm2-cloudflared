#!/usr/bin/env bash
set -e

CLF_SERVICE="${CLF_SERVICE:-clf}"
CLF_BIN="${CLF_BIN:-cloudflared}"
CLF_COMPOSE_FILE="${CLF_COMPOSE_FILE:-docker-compose.yml}"

cloudflared() {
    docker compose -f "$CLF_COMPOSE_FILE" run --rm \
        --entrypoint "$CLF_BIN" \
        "$CLF_SERVICE" \
        "$@"
}

cloudflared-tunnel() {
    local tunnel_name="${1:?Tunnel name required}"
    local domain="${2:?Domain required}"
    local service="${3:-http://${tunnel_name}:7860}"

    docker compose -f "$CLF_COMPOSE_FILE" up \
        -d \
        --force-recreate \
        --no-deps \
        "$CLF_SERVICE"

    docker compose -f "$CLF_COMPOSE_FILE" run --rm \
        --entrypoint /bin/bash \
        "$CLF_SERVICE" \
        /root/.cloudflared/init.sh \
        "$tunnel_name" \
        "$service" \
        "$domain"
}