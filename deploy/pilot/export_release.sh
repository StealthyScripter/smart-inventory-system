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
APP_ID=$(docker image inspect --format '{{.Id}}' "$APP_IMAGE")
PG_ID=$(docker image inspect --format '{{.Id}}' "$POSTGRES_IMAGE")
PLATFORM=$(docker image inspect --format '{{.Os}}/{{.Architecture}}' "$APP_IMAGE")
ARCH=${PLATFORM#*/}
RUBY=$(docker run --rm --entrypoint ruby "$APP_IMAGE" -e 'print RUBY_VERSION')
PG_VERSION=$(docker run --rm --entrypoint postgres "$POSTGRES_IMAGE" --version)
mkdir -p "$OUTPUT"
APP_ARCHIVE="smart-suite-${REVISION:0:12}-$ARCH.tar.gz"
PG_ARCHIVE="postgres-17-$ARCH.tar.gz"
docker save "$APP_IMAGE" | gzip -n > "$OUTPUT/$APP_ARCHIVE"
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
echo "Exported source $REVISION and matching image archives to $OUTPUT. Add verified evidence; security admission is not automatic."
