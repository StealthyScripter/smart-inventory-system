#!/usr/bin/env bash
set -euo pipefail
# Official PostgreSQL image runs this ONLY on a new empty data volume.
[[ ${APP_DATABASE_USER:-} =~ ^[a-z][a-z0-9_]{0,62}$ ]] || { echo 'Invalid app database role' >&2; exit 1; }
app_password=$(cat /run/secrets/app_db_password)
[[ -n "$app_password" ]] || { echo 'Empty app database password' >&2; exit 1; }
# Supply values via stdin; never put passwords in process arguments or shell tracing.
APP_ROLE="$APP_DATABASE_USER" APP_PASSWORD="$app_password" psql --username "$POSTGRES_USER" --dbname postgres --set ON_ERROR_STOP=1 <<'SQL'
\getenv app_role APP_ROLE
\getenv app_password APP_PASSWORD
CREATE ROLE :"app_role" LOGIN PASSWORD :'app_password' NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION;
CREATE DATABASE "primary" OWNER :"app_role";
CREATE DATABASE "cache" OWNER :"app_role";
CREATE DATABASE "queue" OWNER :"app_role";
CREATE DATABASE "cable" OWNER :"app_role";
REVOKE ALL ON DATABASE "primary", "cache", "queue", "cable" FROM PUBLIC;
SQL
unset app_password
