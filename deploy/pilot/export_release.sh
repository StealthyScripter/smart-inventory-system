#!/usr/bin/env bash
# Export verified local images; no deployment, credentials, database or Git push.
set -euo pipefail
umask 077
[[ $# = 3 ]] || { echo 'Usage: export_release.sh APP_IMAGE POSTGRES_IMAGE /absolute/new/package' >&2; exit 2; }
APP_IMAGE=$1; POSTGRES_IMAGE=$2; OUTPUT=$3
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
[[ "$OUTPUT" = /* && ! -e "$OUTPUT" ]] || { echo 'Use an absolute NEW output directory.' >&2; exit 1; }
[[ -z "$(git -C "$ROOT" status --porcelain --untracked-files=all)" ]] || { echo 'Export requires the clean committed release checkout.' >&2; exit 1; }
REVISION=$(git -C "$ROOT" rev-parse HEAD)
[[ "$(docker image inspect --format '{{index .Config.Labels "org.opencontainers.image.revision"}}' "$APP_IMAGE")" = "$REVISION" ]] || { echo 'Application image revision does not match this checkout.' >&2; exit 1; }
[[ "$(docker image inspect --format '{{index .Config.Labels "org.opencontainers.image.revision"}}' "$POSTGRES_IMAGE")" = "$REVISION" ]] || { echo 'Hardened PostgreSQL image revision does not match this checkout.' >&2; exit 1; }
APP_ID=$(docker image inspect --format '{{.Id}}' "$APP_IMAGE")
PG_ID=$(docker image inspect --format '{{.Id}}' "$POSTGRES_IMAGE")
PLATFORM=$(docker image inspect --format '{{.Os}}/{{.Architecture}}' "$APP_IMAGE")
ARCH=${PLATFORM#*/}
RUBY=$(docker run --rm --entrypoint ruby "$APP_IMAGE" -e 'print RUBY_VERSION')
PG_VERSION=$(docker run --rm --entrypoint postgres "$POSTGRES_IMAGE" --version)
mkdir -p "$OUTPUT"
APP_ARCHIVE="smart-suite-${REVISION:0:12}-$ARCH.tar.gz"
PG_ARCHIVE="smart-suite-postgres-${REVISION:0:12}-$ARCH.tar.gz"
APPLICATION_ALIASES=()
for application in inventory property patient; do
  alias="smart-suite-$application:${REVISION:0:12}-ruby$RUBY"
  existing=$(docker image inspect --format '{{.Id}}' "$alias" 2>/dev/null || true)
  [[ -z "$existing" || "$existing" = "$APP_ID" ]] || { echo 'An application release alias already names another image.' >&2; exit 1; }
  docker tag "$APP_IMAGE" "$alias"
  APPLICATION_ALIASES+=("$alias")
done
docker save "$APP_IMAGE" "${APPLICATION_ALIASES[@]}" | gzip -n > "$OUTPUT/$APP_ARCHIVE"
docker save "$POSTGRES_IMAGE" | gzip -n > "$OUTPUT/$PG_ARCHIVE"
(cd "$OUTPUT" && sha256sum "$APP_ARCHIVE" "$PG_ARCHIVE" > SHA256SUMS && sha256sum -c SHA256SUMS)
APP_SHA=$(sha256sum "$OUTPUT/$APP_ARCHIVE" | cut -d' ' -f1)
PG_SHA=$(sha256sum "$OUTPUT/$PG_ARCHIVE" | cut -d' ' -f1)
printf '{\n  "source_revision": "%s",\n  "platform": "%s",\n  "ruby": "%s",\n  "exported_at": "%s",\n  "applications": ["inventory", "property", "patient"],\n  "application_image": {"reference": "%s", "id": "%s", "registry_digests": %s, "created_at": "%s", "size_bytes": %s, "archive": "%s", "archive_sha256": "%s"},\n  "postgres_image": {"reference": "%s", "id": "%s", "archive_load_reference": "%s", "registry_digests": %s, "version": "%s", "size_bytes": %s, "archive": "%s", "archive_sha256": "%s"},\n  "security_admission": "PENDING_OPERATOR_REVIEW",\n  "actual_vps": "NOT_VERIFIED"\n}\n' \
  "$REVISION" "$PLATFORM" "$RUBY" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  "$APP_IMAGE" "$APP_ID" "$(docker image inspect --format '{{json .RepoDigests}}' "$APP_IMAGE")" \
  "$(docker image inspect --format '{{.Created}}' "$APP_IMAGE")" "$(docker image inspect --format '{{.Size}}' "$APP_IMAGE")" "$APP_ARCHIVE" "$APP_SHA" \
  "$POSTGRES_IMAGE" "$PG_ID" "$PG_ID" "$(docker image inspect --format '{{json .RepoDigests}}' "$POSTGRES_IMAGE")" "$PG_VERSION" \
  "$(docker image inspect --format '{{.Size}}' "$POSTGRES_IMAGE")" "$PG_ARCHIVE" "$PG_SHA" > "$OUTPUT/release-manifest.json"
mkdir -p "$OUTPUT/operator-files/deploy" "$OUTPUT/operator-files/docs"
printf '{\n  "feature_baseline": "bcfad035bd94fbbd5db10ed2e026bc688edf9868",\n  "previous_release": "52c03af0d0d437a1361fcf1500f78d2214f0ae83",\n  "source_revision": "%s",\n  "dependency_lock_sha256": "%s",\n  "ruby_base_reference": "%s",\n  "postgres_base_reference": "%s",\n  "postgres_source_revision": "%s"\n}\n' \
  "$REVISION" "$(sha256sum "$ROOT/Gemfile.lock" | cut -d' ' -f1)" \
  "$(docker image inspect --format '{{index .Config.Labels "org.opencontainers.image.base.name"}}' "$APP_IMAGE")" \
  "$(docker image inspect --format '{{index .Config.Labels "org.opencontainers.image.base.name"}}' "$POSTGRES_IMAGE")" \
  "$(docker image inspect --format '{{index .Config.Labels "org.opencontainers.image.revision"}}' "$POSTGRES_IMAGE")" > "$OUTPUT/security-provenance.json"
cp -- "$ROOT/Dockerfile" "$ROOT/.dockerignore" "$OUTPUT/operator-files/"
cp -R -- "$ROOT/deploy/pilot" "$OUTPUT/operator-files/deploy/"
cp -- "$ROOT/docs/production_readiness_checklist.md" "$ROOT/docs/pilot_deployment_preparation.md" "$OUTPUT/operator-files/docs/"
printf '{"inventory":"%s","property":"%s","patient":"%s","shared_image_id":"%s","source_checkout_required_for_build":true}\n' "${APPLICATION_ALIASES[0]}" "${APPLICATION_ALIASES[1]}" "${APPLICATION_ALIASES[2]}" "$APP_ID" > "$OUTPUT/application-references.json"
(cd "$OUTPUT" && find . -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS && sha256sum -c SHA256SUMS >/dev/null)
echo "Exported source $REVISION and matching image archives to $OUTPUT. Add verified evidence; security admission is not automatic."
