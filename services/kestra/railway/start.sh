#!/bin/bash
# Start wrapper for Kestra on Railway (MIT, this template).
set -u
log() { echo "kestra-start: $*"; }
rand() { head -c 64 /dev/urandom | base64 | tr -dc A-Za-z0-9 | head -c 28; }
yq() { printf "'%s'" "$(printf %s "$1" | sed "s/'/''/g")"; }   # YAML single-quoted scalar

case "${PORT:-}" in ""|*[!0-9]*) export PORT=8080 ;; esac
[ "$PORT" = "8081" ] && { log "PORT 8081 is Kestra's management port, using 8080"; export PORT=8080; }

# Basic auth must never start open (Kestra would show its setup page to anyone).
U="${KESTRA_ADMIN_EMAIL:-}"
if ! printf %s "$U" | grep -Eq '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$'; then
  log "KESTRA_ADMIN_EMAIL '$U' is not an e-mail address, using admin@example.com"; U="admin@example.com"
fi
P="${KESTRA_ADMIN_PASSWORD:-}"
if [ ${#P} -lt 8 ] || [ ${#P} -gt 128 ] || ! printf %s "$P" | grep -q '[A-Z]' || ! printf %s "$P" | grep -q '[0-9]'; then
  log "WARNING KESTRA_ADMIN_PASSWORD needs 8-128 characters with an uppercase letter and a digit (got ${#P} characters)."
  log "The login is locked with a random password. Fix: set KESTRA_ADMIN_PASSWORD on this service and redeploy."
  P="Kx7$(rand)"
fi

DBH="${KESTRA_DB_HOST:-}"; DBP="${KESTRA_DB_PORT:-5432}"; case "$DBP" in ""|*[!0-9]*) DBP=5432 ;; esac
URL="${KESTRA_URL:-}"; [ -z "$URL" ] && [ -n "${RAILWAY_PUBLIC_DOMAIN:-}" ] && URL="https://${RAILWAY_PUBLIC_DOMAIN}/"

export KESTRA_CONFIGURATION="$(cat <<YAML
micronaut:
  server:
    port: ${PORT}
datasources:
  postgres:
    url: $(yq "jdbc:postgresql://${DBH}:${DBP}/${KESTRA_DB_NAME:-railway}?sslmode=disable")
    driverClassName: org.postgresql.Driver
    username: $(yq "${KESTRA_DB_USER:-postgres}")
    password: $(yq "${KESTRA_DB_PASSWORD:-}")
kestra:
  server:
    basic-auth:
      username: $(yq "$U")
      password: $(yq "$P")
  repository:
    type: postgres
  queue:
    type: postgres
  storage:
    type: local
    local:
      base-path: /app/storage
  tasks:
    tmp-dir:
      path: /tmp/kestra-wd/tmp
  url: $(yq "$URL")
  anonymous-usage-report:
    enabled: false
  ui-anonymous-usage-report:
    enabled: false
YAML
)"
unset P KESTRA_ADMIN_PASSWORD KESTRA_DB_PASSWORD
mkdir -p /app/storage /tmp/kestra-wd/tmp 2>/dev/null || true
if [ ! -w /app/storage ]; then log "WARNING /app/storage is not writable by $(id -un)"; fi

# Plugins live on the volume so plugins Kestra auto-installs on flow save survive redeploys.
# Jars this image ships replace the ones the previous image shipped (listed in .image-jars).
PD=/app/storage/.plugins
if mkdir -p "$PD" 2>/dev/null; then
  if [ -f "$PD/.image-jars" ]; then while IFS= read -r j; do [ -n "$j" ] && rm -f "$PD/$j"; done < "$PD/.image-jars"; fi
  ls -1 /app/plugins > "$PD/.image-jars" && cp -f /app/plugins/* "$PD/"
  log "plugins: $(ls -1 "$PD" | grep -c '\.jar$') jars in $PD"
else
  PD=/app/plugins
fi

if [ -n "$DBH" ]; then
  log "waiting for Postgres at $DBH:$DBP"
  n=0
  until timeout 3 bash -c "exec 6<>/dev/tcp/$DBH/$DBP" 2>/dev/null; do
    n=$((n + 1)); [ $n -ge 300 ] && { log "Postgres still unreachable, starting anyway"; break; }
    sleep 2
  done
fi
log "starting Kestra standalone on port $PORT (login $U), URL ${URL:-unset}"
exec /app/kestra server standalone --plugins "$PD" ${KESTRA_SERVER_ARGS:-}
