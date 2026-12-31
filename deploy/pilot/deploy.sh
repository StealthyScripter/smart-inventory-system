#!/usr/bin/env bash
# One explicit operator entry point. Local Docker only; never edits DNS/proxies.
set -Eeuo pipefail
umask 077
usage() {
  cat >&2 <<'USAGE'
Usage: deploy.sh /absolute/instance.env OPERATION [OPTIONS]
Operations (one):
  --initialize                 Empty installation; no seeds
  --update --backup-dir DIR    Quiesce, verified backup, migrate, start
  --start | --stop | --restart | --status | --logs
  --migrate --backup-dir DIR   Quiesce, backup, migrate; remain stopped
  --backup DIR                 Quiesced backup, then resume previous services
  --restore DIR                Restore only into empty isolated volumes
  --rollback IMAGE --schema-compatible --backup-dir DIR
Options: --build, --build-postgres (with --build), --websites, --image IMAGE
Legacy invocation with only --backup-dir DIR means --update.
USAGE
  exit 2
}
fail() { echo "ERROR: $*" >&2; exit 1; }
[[ $# -ge 1 ]] || usage
ENV_FILE=$1; shift
[[ "$ENV_FILE" = /* && -f "$ENV_FILE" ]] || usage
OP=; BUILD=0; BUILD_POSTGRES=0; WEBSITES=0; BACKUP_DIR=; RESTORE_DIR=; IMAGE_OVERRIDE=; COMPATIBLE=0
operation() { [[ -z "$OP" ]] || usage; OP=$1; }
while [[ $# -gt 0 ]]; do
  case "$1" in
    --initialize) operation initialize; shift ;;
    --update) operation update; shift ;;
    --start|--stop|--restart|--status|--logs|--migrate) operation "${1#--}"; shift ;;
    --backup) [[ $# -ge 2 ]] || usage; operation backup; BACKUP_DIR=$2; shift 2 ;;
    --restore) [[ $# -ge 2 ]] || usage; operation restore; RESTORE_DIR=$2; shift 2 ;;
    --rollback) [[ $# -ge 2 ]] || usage; operation rollback; IMAGE_OVERRIDE=$2; shift 2 ;;
    --backup-dir) [[ $# -ge 2 ]] || usage; BACKUP_DIR=$2; shift 2 ;;
    --image) [[ $# -ge 2 ]] || usage; IMAGE_OVERRIDE=$2; shift 2 ;;
    --schema-compatible) COMPATIBLE=1; shift ;;
    --build) BUILD=1; shift ;;
    --build-postgres) BUILD_POSTGRES=1; shift ;;
    --websites) WEBSITES=1; shift ;;
    *) usage ;;
  esac
done
[[ -n "$OP" ]] || { [[ -n "$BACKUP_DIR" ]] && OP=update; }
[[ -n "$OP" ]] || usage
[[ "$BUILD_POSTGRES" = 0 || "$BUILD" = 1 ]] || fail '--build-postgres requires --build.'
case "$OP" in update|migrate|rollback) [[ "$BACKUP_DIR" = /* ]] || usage ;; esac
[[ "$OP" != rollback || "$COMPATIBLE" = 1 ]] || fail 'Rollback needs an explicit --schema-compatible decision; otherwise restore into a NEW instance.'
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_DIR=$(cd -- "$SCRIPT_DIR/../.." && pwd)
FILES=(-f "$SCRIPT_DIR/compose.yml")
[[ "$WEBSITES" = 0 ]] || FILES+=(-f "$SCRIPT_DIR/websites.compose.yml")
command -v docker >/dev/null || fail 'Docker is required.'
command -v flock >/dev/null || fail 'flock (util-linux) is required.'
case "${DOCKER_HOST:-$(docker context inspect --format '{{.Endpoints.docker.Host}}')}" in unix://*) ;; *) fail 'Use a local Unix Docker socket.' ;; esac
compose() { docker compose --env-file "$ENV_FILE" "${FILES[@]}" "$@"; }
compose version >/dev/null
compose config --quiet
config_value() { compose config --environment | while IFS='=' read -r key value; do [[ "$key" != "$1" ]] || printf '%s\n' "$value"; done; }
APP_PRODUCT=$(config_value APP_PRODUCT); APP_HOST=$(config_value APP_HOST); APP_PORT=$(config_value APP_PORT)
ORGANIZATION_KEY=$(config_value ORGANIZATION_KEY); APP_DATABASE_USER=$(config_value APP_DATABASE_USER)
[[ "$APP_PRODUCT" =~ ^(inventory|property|patient)$ ]] || fail 'Invalid APP_PRODUCT.'
[[ "$ORGANIZATION_KEY" =~ ^[a-z0-9][a-z0-9_-]{1,40}$ ]] || fail 'Invalid ORGANIZATION_KEY.'
PROJECT="$ORGANIZATION_KEY-$APP_PRODUCT"
compose() { docker compose --project-name "$PROJECT" --env-file "$ENV_FILE" "${FILES[@]}" "$@"; }
[[ "$WEBSITES" = 0 || "$APP_PRODUCT" != inventory ]] || fail 'Website overlay is only for Property/Patient.'
[[ "$APP_DATABASE_USER" =~ ^[a-z][a-z0-9_]{0,62}$ ]] || fail 'Invalid database role.'
[[ "$APP_HOST" =~ ^[a-z0-9][a-z0-9.-]*$ && "$APP_HOST" != *.invalid && "$APP_HOST" != *REPLACE* ]] || fail 'Set APP_HOST to localhost or the intended real hostname.'
[[ "$APP_PORT" =~ ^[0-9]+$ && "$APP_PORT" -ge 1024 && "$APP_PORT" -le 65535 ]] || fail 'APP_PORT must be 1024..65535.'
[[ "$(config_value PILOT_LOCALHOST_HTTP)" != 1 || "$APP_HOST" = localhost ]] || fail 'Local HTTP is restricted to literal localhost.'
if [[ "$OP" != status && "$OP" != logs && "$OP" != stop ]]; then
  for setting in DB_ADMIN_PASSWORD_FILE APP_DB_PASSWORD_FILE SECRET_KEY_BASE_FILE RAILS_MASTER_KEY_FILE SMTP_PASSWORD_FILE; do
    secret_path=$(config_value "$setting")
    [[ "$secret_path" = /* && -f "$secret_path" && -r "$secret_path" ]] || fail "Missing/unreadable external file for $setting."
  done
  for setting in DB_ADMIN_PASSWORD_FILE APP_DB_PASSWORD_FILE SECRET_KEY_BASE_FILE; do
    [[ -s "$(config_value "$setting")" ]] || fail "Empty required secret file for $setting."
  done
fi
if [[ -n "$IMAGE_OVERRIDE" ]]; then export APP_IMAGE=$IMAGE_OVERRIDE; fi
APP_IMAGE=$(config_value APP_IMAGE)
POSTGRES_IMAGE=$(config_value POSTGRES_IMAGE)
[[ "$APP_IMAGE" = *@sha256:* || "$APP_IMAGE" = *:* && "$APP_IMAGE" != *:latest && "$APP_IMAGE" != *REPLACE* ]] || fail 'Select an immutable image tag/digest.'
[[ "$POSTGRES_IMAGE" = *@sha256:* || "$POSTGRES_IMAGE" = *:* && "$POSTGRES_IMAGE" != *:latest && "$POSTGRES_IMAGE" != *REPLACE* ]] || fail 'Select an immutable PostgreSQL image tag/digest.'
if [[ "$OP" = status ]]; then compose ps; exit; fi
if [[ "$OP" = logs ]]; then exec docker compose --project-name "$PROJECT" --env-file "$ENV_FILE" "${FILES[@]}" logs --tail 100 --follow web worker db; fi
LOCK_ROOT="${XDG_RUNTIME_DIR:-/tmp}/smart-suite-operator-$UID"
mkdir -p "$LOCK_ROOT"; chmod 700 "$LOCK_ROOT"
exec 9>"$LOCK_ROOT/$PROJECT.lock"
flock -n 9 || fail 'Another operation is active for this project.'
trap 'echo "Operation failed for $PROJECT. Preserve its volumes and inspect status/logs; migration/restore failures leave writers stopped. No automatic rollback was attempted." >&2' ERR
if [[ "$OP" = stop ]]; then compose stop web worker db; exit; fi
service_containers() {
  docker ps --all --quiet --filter "label=com.docker.compose.project=$PROJECT" \
    --filter "label=com.docker.compose.service=$1" --filter "label=com.docker.compose.oneoff=False"
}
ensure_no_oneoff_writers() {
  local service
  for service in web worker; do
    [[ -z "$(docker ps --quiet --filter "label=com.docker.compose.project=$PROJECT" --filter "label=com.docker.compose.service=$service" --filter "label=com.docker.compose.oneoff=True")" ]] || fail 'Stop active one-off console/task writers before a quiesced backup; no services were stopped.'
  done
}
check_port() {
  command -v ss >/dev/null || fail 'ss (iproute2) is required for port checks.'
  if [[ -n "$(ss -H -ltn "( sport = :$APP_PORT )")" ]]; then
    local web_id; web_id=$(service_containers web)
    [[ -n "$web_id" ]] && docker inspect --format '{{json .NetworkSettings.Ports}}' "$web_id" | grep -Fq "\"HostPort\":\"$APP_PORT\"" || fail "Port $APP_PORT is occupied by another listener."
  fi
}
case "$OP" in initialize|update|start|restart|restore|rollback) check_port ;; esac
check_disk() {
  local directory=$1 minimum available
  minimum=$(config_value MIN_FREE_DISK_MB)
  minimum=${minimum:-4096}
  [[ "$minimum" =~ ^[0-9]+$ && "$minimum" -ge 256 ]] || fail 'MIN_FREE_DISK_MB must be an integer of at least 256.'
  while [[ ! -d "$directory" ]]; do directory=$(dirname -- "$directory"); done
  available=$(df -Pk -- "$directory" | awk 'END { print int($4 / 1024) }')
  [[ "$available" =~ ^[0-9]+$ && "$available" -ge "$minimum" ]] || fail "Insufficient disk space: need at least $minimum MiB free at $directory."
  echo "Disk preflight: $available MiB available at $directory (minimum $minimum MiB)."
}
check_disk "$REPO_DIR"
[[ -z "$BACKUP_DIR" ]] || check_disk "$BACKUP_DIR"
if [[ "$BUILD_POSTGRES" = 0 ]]; then
  docker image inspect "$POSTGRES_IMAGE" >/dev/null 2>&1 || fail 'PostgreSQL image missing: load the verified archive or use --build --build-postgres.'
else
  [[ "$POSTGRES_IMAGE" != *@* && "$POSTGRES_IMAGE" = smart-suite-postgres:* ]] || fail 'Build PostgreSQL into a new smart-suite-postgres release tag.'
  docker image inspect "$POSTGRES_IMAGE" >/dev/null 2>&1 && fail 'PostgreSQL release tag already exists; use the verified image without --build-postgres.'
fi

if [[ "$BUILD" = 1 ]]; then
  [[ "$OP" = initialize || "$OP" = update ]] || fail '--build applies only to initialize/update.'
  [[ -z "$(git -C "$REPO_DIR" status --porcelain --untracked-files=all)" ]] || fail 'Build requires a clean committed checkout.'
  docker image inspect "$APP_IMAGE" >/dev/null 2>&1 && fail 'Release tag already exists; use it without --build or select a new tag.'
  df -h "$REPO_DIR"
  docker build --pull --no-cache-filter base --build-arg "RUBY_VERSION=$(config_value PILOT_RUBY_VERSION)" \
    --label "org.opencontainers.image.revision=$(git -C "$REPO_DIR" rev-parse HEAD)" \
    --label "org.opencontainers.image.created=$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    --tag "$APP_IMAGE" --file "$REPO_DIR/Dockerfile" "$REPO_DIR"
  if [[ "$BUILD_POSTGRES" = 1 ]]; then
    docker build --pull --no-cache-filter runtime \
      --label "org.opencontainers.image.revision=$(git -C "$REPO_DIR" rev-parse HEAD)" \
      --label "org.opencontainers.image.created=$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
      --tag "$POSTGRES_IMAGE" --file "$SCRIPT_DIR/Dockerfile.postgres" "$REPO_DIR"
  fi
fi
docker image inspect "$APP_IMAGE" >/dev/null 2>&1 || fail 'Image missing: load the verified archive, pull the exact image, or use --build.'
image_revision() { docker image inspect --format '{{index .Config.Labels "org.opencontainers.image.revision"}}' "$APP_IMAGE"; }
[[ "$(image_revision)" =~ ^[0-9a-f]{40}$ ]] || fail 'Image lacks a full source revision label; use a verified release image.'
verify_archive() {
  local archive=$1
  tar -tzf "$archive" | awk 'BEGIN{bad=0} /^\// || /(^|\/)\.\.($|\/)/ {bad=1} END{exit bad}' || fail 'Unsafe archive paths.'
  tar -tvzf "$archive" | awk 'substr($0,1,1)!="-" && substr($0,1,1)!="d" {bad=1} END{exit bad}' || fail 'Archive links/special files are not accepted.'
}
backup() {
  ensure_no_oneoff_writers
  [[ "$BACKUP_DIR" = /* && ! -e "$BACKUP_DIR" ]] || fail 'Backup path must be absolute and new.'
  mkdir -p "$BACKUP_DIR"; chmod 700 "$BACKUP_DIR"
  local running_web; running_web=$(service_containers web)
  if [[ -n "$running_web" ]]; then
    docker image inspect --format '{{.Id}} {{index .Config.Labels "org.opencontainers.image.revision"}}' "$(docker inspect --format '{{.Image}}' "$running_web")" > "$BACKUP_DIR/previous-image.txt"
  fi
  compose stop web worker
  # Start the EXISTING database without changing its image before the backup.
  # A missing database must fail rather than create a misleading empty backup.
  compose start --wait --wait-timeout 120 db
  compose exec -T db psql -U postgres -d postgres -v ON_ERROR_STOP=1 -Atc 'SELECT 1' >/dev/null
  docker inspect --format '{{.Image}}' "$(service_containers db)" > "$BACKUP_DIR/previous-postgres-image.txt"
  for database in primary cache queue cable; do
    compose exec -T db pg_dump -U postgres -d "$database" --format=custom --no-owner --no-privileges > "$BACKUP_DIR/$database.dump"
    test -s "$BACKUP_DIR/$database.dump"
    compose exec -T db pg_restore --list < "$BACKUP_DIR/$database.dump" >/dev/null
  done
  compose run --rm --no-deps -T --entrypoint tar web -C /rails/storage -czf - . > "$BACKUP_DIR/attachments.tar.gz"
  verify_archive "$BACKUP_DIR/attachments.tar.gz"
  compose config > "$BACKUP_DIR/compose-resolved.yml"
  compose images > "$BACKUP_DIR/images.txt"
  compose ps --all --format json > "$BACKUP_DIR/containers.json"
  cp -- "$ENV_FILE" "$BACKUP_DIR/instance.env"
  docker image inspect --format '{{.Id}} {{index .Config.Labels "org.opencontainers.image.revision"}}' "$APP_IMAGE" > "$BACKUP_DIR/selected-image.txt"
  compose exec -T db psql -U postgres -d primary -Atc 'SELECT version FROM schema_migrations ORDER BY version' > "$BACKUP_DIR/schema-versions.txt"
  if [[ "$WEBSITES" = 1 ]]; then
    cp -- "$(config_value PUBLIC_WEBSITES_FILE)" "$BACKUP_DIR/websites.json"
    tar -C "$(config_value PUBLIC_WEBSITE_ASSETS_DIR)" -czf "$BACKUP_DIR/website-assets.tar.gz" .
    verify_archive "$BACKUP_DIR/website-assets.tar.gz"
  fi
  (cd -- "$BACKUP_DIR" && sha256sum ./*.dump ./*.tar.gz ./*.env ./*.yml ./*.txt ./*.json > SHA256SUMS && sha256sum -c SHA256SUMS >/dev/null)
  touch "$BACKUP_DIR/COMPLETE"
  echo "Verified private backup: $BACKUP_DIR (secret files require separate encrypted recovery)."
}
wait_database() {
  compose up -d --wait --wait-timeout 120 db
  compose exec -T db psql -U postgres -d postgres -v ON_ERROR_STOP=1 -Atc 'SELECT 1' >/dev/null
}
check_migrations() { compose run --rm --no-deps -T web ./bin/rails runner deploy/pilot/check_migrations.rb; }
start_services() {
  compose up -d --wait --wait-timeout 180 --no-build --pull never web worker
  curl --fail --silent --show-error --max-time 15 --header "Host: $APP_HOST" "http://127.0.0.1:$APP_PORT/up" >/dev/null
  compose run --rm --no-deps -T web ./bin/rails runner deploy/pilot/runtime_check.rb
  compose ps
  local running_image running_revision
  running_image=$(docker inspect --format '{{.Image}}' "$(service_containers web)")
  running_revision=$(docker image inspect --format '{{index .Config.Labels "org.opencontainers.image.revision"}}' "$running_image")
  echo "Running $PROJECT image=$APP_IMAGE id=$running_image revision=$running_revision"
}
case "$OP" in
  backup)
    running=$(compose ps --services --status running | grep -E '^(web|worker)$' || true)
    backup
    if [[ -n "$running" ]]; then while read -r service; do compose up -d --wait --no-build --pull never "$service"; done <<< "$running"; fi ;;
  restore)
    [[ "$RESTORE_DIR" = /* && -f "$RESTORE_DIR/COMPLETE" ]] || fail 'Use an absolute completed backup path.'
    (cd -- "$RESTORE_DIR" && sha256sum -c SHA256SUMS >/dev/null)
    verify_archive "$RESTORE_DIR/attachments.tar.gz"
    [[ -z "$(compose ps -q web worker)" ]] || fail 'Restore requires a new isolated instance, without active writers.'
    wait_database
    for database in primary cache queue cable; do
      [[ "$(compose exec -T db psql -U postgres -d "$database" -Atc "SELECT count(*) FROM pg_tables WHERE schemaname='public'")" = 0 ]] || fail 'Restore target database is not empty; preserve it and choose a new project.'
    done
    [[ -z "$(compose run --rm --no-deps -T --entrypoint sh web -c 'find /rails/storage -type f ! -name .keep -print -quit')" ]] || fail 'Restore attachment volume is not empty.'
    for database in primary cache queue cable; do
      compose exec -T db pg_restore -U postgres --dbname "$database" --role "$APP_DATABASE_USER" --no-owner --no-privileges --exit-on-error --single-transaction < "$RESTORE_DIR/$database.dump"
    done
    compose run --rm --no-deps -T --entrypoint tar web -C /rails/storage --no-same-owner -xzf - < "$RESTORE_DIR/attachments.tar.gz"
    check_migrations
    echo 'Restore complete; writers remain STOPPED. Review queued jobs and SMTP, then run --start.' ;;
  initialize|update|migrate|rollback)
    if [[ "$OP" = initialize ]]; then
      [[ -z "$(compose ps --all -q)" ]] || fail 'Initial deployment requires a new project; use --update for existing installations.'
      wait_database
      [[ "$(compose exec -T db psql -U postgres -d primary -Atc "SELECT count(*) FROM pg_tables WHERE schemaname='public'")" = 0 ]] || fail 'Initial primary database is not empty; use a controlled update.'
      compose run --rm --no-deps -T web ./bin/rails runner deploy/pilot/initialize_auxiliary.rb
    else
      backup
      wait_database
    fi
    if [[ "$OP" != rollback ]]; then compose run --rm --no-deps -T web ./bin/rails db:migrate:primary; fi
    check_migrations
    [[ "$OP" = migrate ]] || start_services ;;
  start|restart)
    wait_database
    check_migrations
    [[ "$OP" != restart ]] || compose stop web worker
    start_services ;;
  *) usage ;;
esac
