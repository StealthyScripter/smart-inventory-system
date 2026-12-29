#!/usr/bin/env bash
# Explicit operator invocation only; never connects to a VPS or configures its proxy.
set -euo pipefail
umask 077
usage() {
  echo "Usage: $0 /absolute/path/instance.env [--initialize | --backup-dir /absolute/new/backup] [--build] [--websites]" >&2
  exit 2
}
[[ $# -ge 1 ]] || usage
ENV_FILE=$1; shift
[[ "$ENV_FILE" = /* && -f "$ENV_FILE" ]] || usage
INITIALIZE=0; BUILD=0; WEBSITES=0; BACKUP_DIR=
while [[ $# -gt 0 ]]; do
  case "$1" in
    --initialize) INITIALIZE=1; shift ;;
    --build) BUILD=1; shift ;;
    --websites) WEBSITES=1; shift ;;
    --backup-dir) [[ $# -ge 2 ]] || usage; BACKUP_DIR=$2; shift 2 ;;
    *) usage ;;
  esac
done
[[ "$INITIALIZE" = 1 && -z "$BACKUP_DIR" || "$INITIALIZE" = 0 && "$BACKUP_DIR" = /* ]] || usage
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_DIR=$(cd -- "$SCRIPT_DIR/../.." && pwd)
COMPOSE_FILE="$SCRIPT_DIR/compose.yml"
COMPOSE_FILES=(-f "$COMPOSE_FILE")
if [[ "$WEBSITES" = 1 ]]; then COMPOSE_FILES+=(-f "$SCRIPT_DIR/websites.compose.yml"); fi
compose() { docker compose --env-file "$ENV_FILE" "${COMPOSE_FILES[@]}" "$@"; }
command -v docker >/dev/null
compose version >/dev/null
# Remote contexts are intentionally unsupported by this local operator command.
case "${DOCKER_HOST:-$(docker context inspect --format '{{.Endpoints.docker.Host}}')}" in
  unix://*) ;;
  *) echo 'Use a local Unix Docker socket on the selected server.' >&2; exit 1 ;;
esac
[[ -z "${DOCKER_CONTEXT:-}" || "$DOCKER_CONTEXT" = "$(docker context show)" ]] || exit 1
compose config --quiet
config_value() {
  compose config --environment | while IFS='=' read -r key value; do
    if [[ "$key" = "$1" ]]; then printf '%s\n' "$value"; fi
  done
}
APP_IMAGE=$(config_value APP_IMAGE)
APP_HOST=$(config_value APP_HOST)
APP_PORT=$(config_value APP_PORT)
APP_PRODUCT=$(config_value APP_PRODUCT)
[[ "$APP_PRODUCT" = inventory || "$APP_PRODUCT" = property || "$APP_PRODUCT" = patient ]] || exit 1
[[ "$WEBSITES" = 0 || "$APP_PRODUCT" = property || "$APP_PRODUCT" = patient ]] || {
  echo 'The websites overlay is only for Property and Patient.' >&2; exit 1;
}
[[ -n "$APP_IMAGE" && "$APP_IMAGE" != *:latest && "$APP_HOST" != *.invalid && "$APP_HOST" != *REPLACE* ]] || {
  echo 'Set a release image and actual hostname in the external instance configuration.' >&2; exit 1;
}
[[ "$APP_PORT" =~ ^[0-9]+$ ]] || exit 1
if [[ "$BUILD" = 1 ]]; then
  git -C "$REPO_DIR" rev-parse --verify HEAD >/dev/null
  [[ -z "$(git -C "$REPO_DIR" status --porcelain)" ]] || {
    echo 'Build only from a clean committed checkout.' >&2; exit 1;
  }
  # Never silently replace an already loaded/tagged release image.
  if docker image inspect "$APP_IMAGE" >/dev/null 2>&1; then
    echo 'Release tag already exists; use that image or choose a new candidate tag.' >&2; exit 1
  fi
  df -h "$REPO_DIR"
  docker build --pull --build-arg "RUBY_VERSION=$(config_value PILOT_RUBY_VERSION)" \
    --label "org.opencontainers.image.revision=$(git -C "$REPO_DIR" rev-parse HEAD)" \
    --tag "$APP_IMAGE" --file "$REPO_DIR/Dockerfile" "$REPO_DIR"
fi
# Fail before stopping anything if the selected application image is unavailable.
docker image inspect "$APP_IMAGE" >/dev/null
if [[ "$INITIALIZE" = 0 ]]; then
  [[ ! -e "$BACKUP_DIR" ]] || { echo 'Backup destination must be new.' >&2; exit 1; }
  mkdir -p -- "$BACKUP_DIR"
  compose stop web worker
  for database in primary cache queue cable; do
    compose exec -T db pg_dump -U postgres -d "$database" --format=custom --no-owner --no-privileges > "$BACKUP_DIR/$database.dump"
    test -s "$BACKUP_DIR/$database.dump"
  done
  compose run --rm --no-deps -T --entrypoint tar web -C /rails/storage -czf - . > "$BACKUP_DIR/attachments.tar.gz"
  tar -tzf "$BACKUP_DIR/attachments.tar.gz" >/dev/null
  compose config > "$BACKUP_DIR/compose-resolved.yml"
  compose images > "$BACKUP_DIR/images.txt"
  cp -- "$ENV_FILE" "$BACKUP_DIR/instance.env"
  if [[ "$WEBSITES" = 1 ]]; then
    cp -- "$(config_value PUBLIC_WEBSITES_FILE)" "$BACKUP_DIR/websites.json"
    tar -C "$(config_value PUBLIC_WEBSITE_ASSETS_DIR)" -czf "$BACKUP_DIR/website-assets.tar.gz" .
    tar -tzf "$BACKUP_DIR/website-assets.tar.gz" >/dev/null
    (cd -- "$BACKUP_DIR" && sha256sum websites.json website-assets.tar.gz > WEBSITE_SHA256SUMS && sha256sum -c WEBSITE_SHA256SUMS)
  fi
  (cd -- "$BACKUP_DIR" && sha256sum ./*.dump attachments.tar.gz instance.env compose-resolved.yml images.txt > SHA256SUMS && sha256sum -c SHA256SUMS)
  touch "$BACKUP_DIR/COMPLETE"
  # Any failure leaves the selected application stopped for investigation.
fi
compose up -d --wait db
if [[ "$INITIALIZE" = 1 ]]; then
  # This existing initializer refuses nonempty auxiliary databases.
  compose run --rm --no-deps -T web ./bin/rails runner deploy/pilot/initialize_auxiliary.rb
fi
compose run --rm --no-deps -T web ./bin/rails db:migrate:primary
compose run --rm --no-deps -T web ./bin/rails db:migrate:status:primary
compose up -d --wait --no-build --pull never web worker
compose ps
curl --fail --silent --show-error --header "Host: $APP_HOST" "http://127.0.0.1:$APP_PORT/up"
printf '\nLocal startup complete. Verify external HTTPS, sign-in, worker and private files using the runbook.\n'
