# SmartSuite pilot deployment handbook

This is the single operator entry point for the shared repository's Inventory,
Property and Patient instances. Feature development is frozen. These commands do
not configure DNS, install a proxy, access a VPS or provision organizations.
The operator selects the release and runs commands on the intended server.
Current compatible security-follow-up artifacts belong to `tmp/v1-security-followup/package/`.
The previous packages remain unchanged at `tmp/v1-security-release/package/` and
`tmp/v1-pilot-release/package/`. These packages are not committed. The feature
baseline is `bcfad035bd94fbbd5db10ed2e026bc688edf9868`. Earlier
`79ae084` and `4deb1ab` images do not contain that final Inventory implementation.
The final release manifest records the exact release-engineering source/image SHA.

## Architecture and prerequisites

Inventory is **one shared marketplace deployment** for its participating merchants;
do not create separate merchant databases. Property/Patient each use one Compose
project per **organization/application**. Each project has web, existing Solid Queue
worker, dedicated PostgreSQL service, four logical databases (primary/cache/queue/
cable), private attachment volume, database volume and isolated networks. Only
web publishes a port, always on `127.0.0.1`. No global container/volume names and
no separate instance per rental unit. Account/clinic/property memberships remain
authoritative; hostname possession never grants private access.

Use Linux Docker Engine and the Compose plugin supporting `up --wait`, Bash,
`flock` (util-linux), `ss` (iproute2), curl, Git, OpenSSL, tar and SHA256 tools.
The verified image architecture is recorded in its manifest; an amd64 archive
requires an amd64 VPS. Other architectures require a native rebuild and testing.
Budget approximately **4 vCPU, 8 GB RAM and 40+ GB free SSD** for the three pilot
instances and build/backup headroom; allow more disk for uploads, retained images
and backups. Limits are starting bounds, not a load/capacity certification.

Before installation, inspect CPU architecture, RAM/swap, free disk, existing
services, Docker context and unused ports. Confirm firewall denies PostgreSQL and
worker ingress. Public-domain operation additionally needs existing proxy/TLS,
correct DNS, authorized SMTP, independent secrets and encrypted offsite recovery.
Actual VPS HTTPS, SMTP and offsite recovery are not certified by local checks.
Never run global prune, `down -v`, database reset or seed commands.

The web container probes `/up` through Ruby's existing HTTP library, with a fixed
loopback destination and explicit configured Host header. It does not use an
environment HTTP proxy and rejects redirects or error responses. Curl remains a
host-side deployment prerequisite; it is not needed in the application image.
The Compose probe retains the previous curl command only for rollback images
that predate the helper. This does not approve older images for public use.

## 1. Obtain and select the release

```bash
git clone git@github.com:StealthyScripter/smart-inventory-system.git
cd smart-inventory-system
git switch main
git pull --ff-only origin main
git status --short
git rev-parse HEAD   # Must equal the approved release manifest's source revision.
```

For an existing checkout, omit clone. Preserve local work; never force-reset it.
The release author commits locally; the operator pushes with `git push origin main`.
No script pushes Git or deploys remotely.

## 2. External configuration and secrets

Use a separate directory/file for every organization/application, outside Git:

```text
/etc/smart-suite/ORGANIZATION-inventory/instance.env
/etc/smart-suite/ORGANIZATION-property/instance.env
/etc/smart-suite/ORGANIZATION-patient/instance.env
```

Copy the matching template from `examples/{inventory,property,patient}-localhost.env.example`
or `examples/{inventory,property,patient}-production.env.example`. Do not source
these files as shell scripts. Docker Compose reads them. Each file selects:

- `MIN_FREE_DISK_MB` (default 4096 MiB; check additional volume/backup capacity),
  `INVENTORY_TIME_ZONE` (default Africa/Nairobi; existing clinic/property organization
  timezone settings remain authoritative).
- Unique `ORGANIZATION_KEY` (2–41 lower-case letters/digits/underscore/hyphen),
  `APP_PRODUCT`, `APP_DATABASE_USER`, immutable `APP_IMAGE` and unused `APP_PORT`.
- Separate external secret-file paths, SMTP and existing operational settings.
- `APP_HOST=localhost` / `PILOT_LOCALHOST_HTTP=1` for the approved HTTP loopback
  profile; public operation uses an exact hostname and `PILOT_LOCALHOST_HTTP=0`.
- Exact per-application public URLs. Never use old localhost review credentials
  against a different database; the launcher does not create review identities.

In a privileged operator shell, adapt this for **each** instance:

```bash
umask 077
INSTANCE_DIR=/etc/smart-suite/ORGANIZATION-property
install -d -m 0700 "$INSTANCE_DIR" "$INSTANCE_DIR/secrets"
install -m 0600 deploy/pilot/examples/property-localhost.env.example "$INSTANCE_DIR/instance.env"
for name in db_admin_password app_db_password secret_key_base; do
  test ! -e "$INSTANCE_DIR/secrets/$name"
  openssl rand -hex 64 > "$INSTANCE_DIR/secrets/$name"
  chmod 0444 "$INSTANCE_DIR/secrets/$name"
done
# Install the existing master key from the approved secret store if encrypted
# credentials are used. Otherwise create an EMPTY file, without replacing a key.
test ! -e "$INSTANCE_DIR/secrets/rails_master_key"
install -m 0444 /dev/null "$INSTANCE_DIR/secrets/rails_master_key"
# Install the SMTP password securely if authentication is used; otherwise empty.
test ! -e "$INSTANCE_DIR/secrets/smtp_password"
install -m 0444 /dev/null "$INSTANCE_DIR/secrets/smtp_password"
```

Edit only the external configuration with actual values and absolute paths.
Secret files must be readable by container UIDs; their root-owned host directory
is `0700`, and only explicitly selected secrets are mounted into each container.
Do not print, commit, email or include secrets in a public release bundle. Back up
keys separately using the existing encrypted recovery arrangements.

### Explicit local and public website mappings

Property and Patient use `--websites`. Copy the corresponding
`property-websites.example.json` / `patient-websites.example.json` into the external
instance directory and replace IDs with **explicit existing records**. Create the
external `website-assets` directory. Never infer an account/property from a name.
Public names, photos, services, hours and contacts require operator approval;
prototype fictional content is not a production default. Private documents must
not be copied to this public-image directory.

The template JSON maps prefixes under `SUITE_ROOT_DOMAIN`, including `@` for the
corporate website, product-level software websites and explicit organization hosts.
Each property entry names both `account_id` and `property_id`; healthcare entries
name `account_id`. Unknown hosts fail closed. Multiple authorized properties may
share a manager's existing instance. This adds no new tenancy/role model.

For localhost, `SUITE_LOCAL_SITE=springhouse.smartproperty` or
`uzimahc.smartpatient` explicitly aliases **that one configured entry** to literal
localhost. It cannot select a software/company page or an unassigned organization.
The local profile authorizes only localhost, retains Secure/HttpOnly/SameSite=Lax
host-only cookies, CSRF token/origin checks and instance-specific cookie names.
Chrome's literal-localhost Secure-cookie exception is required; `127.0.0.1` and
arbitrary HTTP hostnames are not supported browser-login substitutes. This profile
was explicitly approved for local HTTP; it never enables public HTTP sessions.

## 3. Build once or load the verified image

All three applications use the same immutable runtime image, selected explicitly
by `APP_PRODUCT`; source is not duplicated. Set the same verified image reference
in their separate env files. An explicit build requires a clean committed checkout
and refuses to overwrite an existing release tag. Base-stage caching is bypassed
on release builds so `apt-get update/install` picks up supported security patches;
existing application gem versions are unchanged. The Docker BuildKit frontend must support
`--no-cache-filter`. Verified archives retain the exact tested package versions.
The asset-build dummy secret file is removed before the final image is assembled;
runtime secrets remain external and mandatory.

The Ruby base is pinned by version, Debian release and official image digest.
Production keeps the Nokogiri 1.19.8 Ruby API but builds its source variant against
checksum-pinned official libxml2 2.15.4 and libxslt 1.1.45 in an isolated build
stage. `mini_portile2` is the source gem's necessary build dependency; existing
platform locks and Bundler version remain. Normal workstation builds retain their
existing native-gem selection unless `NOKOGIRI_USE_SYSTEM_LIBRARIES=true` is set.
Only the shared libraries, provenance and licenses enter the runtime; build tools,
source archives and XML command-line utilities do not. Native library versions
and advisory mappings are recorded in `native-libraries.json` and release evidence.
The new XML library's retired legacy network loaders are not used by any existing
application workflow; no XML URL-fetch or transformation feature is introduced.
The application does not implement libvips transformations (`image_processing`
is not installed and no blob variant/preview is called), so libvips and the system
SQLite CLI are excluded; native gem SQLite support, uploads, downloads, original
images and existing PDF exports remain. No gem/framework upgrade is implied.

`deploy/pilot/Dockerfile.postgres` derives from the pinned PostgreSQL 17.12
Bookworm image. It retains server/client binaries, libc/ICU, locales, data format,
entrypoint and SCRAM configuration. It removes build-only GPG tools and their
unused SQLite dependency, and starts as the existing `postgres` user directly,
making gosu unnecessary. APT/gpgv signature verification remains enabled. Existing
data must already have its standard postgres ownership; do not override the image
user or automatically change ownership of unknown volumes. No libc/musl switch,
collation migration or PostgreSQL major upgrade is performed.
The database also drops Linux capabilities and enables no-new-privileges, like
web/worker; normal PostgreSQL, initialization and backup commands run as postgres
without those capabilities. Database role definitions and SCRAM remain unchanged.

For a source build, set `POSTGRES_IMAGE=smart-suite-postgres:RELEASE-pg17.12`
using the same release SHA prefix as APP_IMAGE, and add `--build-postgres` to the
first `--build` invocation. It builds both shared images once. For prebuilt images,
load both archives and omit both build flags. The exporter requires both image
source labels to match the clean checkout, and records base identities and the
Gemfile.lock checksum in `security-provenance.json`. Residual findings require
operator review; removal of an unused component is not a patch to a retained one.

```bash
RELEASE=$(git rev-parse --short=12 HEAD)
# Set APP_IMAGE=smart-suite:$RELEASE-ruby3.4.13 in each instance.env.
# Either let the FIRST initial deployment build once (next section), OR:
docker build --pull --no-cache-filter base --build-arg RUBY_VERSION=3.4.13 \
  --label "org.opencontainers.image.revision=$(git rev-parse HEAD)" \
  --label "org.opencontainers.image.created=$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  -t "smart-suite:$RELEASE-ruby3.4.13" .
```

To use transferred verified archives instead:

```bash
cd /absolute/private/release-package
sha256sum -c SHA256SUMS
docker load -i smart-suite-RELEASE-amd64.tar.gz
docker load -i postgres-17-amd64.tar.gz
# Compare loaded image IDs with release-manifest.json before running them.
# For archive mode, set POSTGRES_IMAGE to postgres_image.archive_load_reference
# (the full sha256 image ID) in each external instance.env.
```

A digest-selected PostgreSQL archive loads by image ID, without a repository tag.
Do not assume `docker load` restores registry manifest aliases. Its manifest's
`archive_load_reference` is the supported immutable local reference for prebuilt/
offline operation. The pinned upstream registry reference remains available for
online pulls; both are verified against the same PostgreSQL image ID.

Image IDs are content hashes. A registry manifest digest is recorded only if
actually available; a local build is not claimed to have a registry digest.
Archives, scans, databases and private evidence remain outside Git. Export already
verified images reproducibly from the clean matching source checkout with:

```bash
./deploy/pilot/export_release.sh "smart-suite:$RELEASE-ruby3.4.13" \
  'postgres:17-bookworm@sha256:b05ed042e6779f57c6a9b67eb475035c254a7ac8b6dfb1280491aa5bd83da3b8' \
  /absolute/new/private/release-package
```

The export helper checks the source label, records runtime/platform/image IDs,
registry digests where available, sizes, timestamps and archive SHA256s. It never
copies credentials, databases or attachments and never grants security admission.

## 4. First installation

With external files configured, use **new project names/empty volumes**:

```bash
./deploy/pilot/deploy.sh /etc/smart-suite/ORGANIZATION-inventory/instance.env --initialize --build --build-postgres
./deploy/pilot/deploy.sh /etc/smart-suite/ORGANIZATION-property/instance.env --initialize --websites
./deploy/pilot/deploy.sh /etc/smart-suite/ORGANIZATION-patient/instance.env --initialize --websites
```

Omit `--build` for a prebuilt image or an image built by the preceding command.
Do not pass `--build` three times for the same tag: it is intentionally immutable.
Property/Patient without public websites can omit the overlay; their ordinary
existing organization chooser still applies, and no arbitrary account is selected.

The script validates configuration/context/port/image, starts and waits for the
selected database, refuses a nonempty initial primary database, initializes only
empty auxiliary schemas through the existing guarded initializer, runs standard
`db:migrate:primary`, checks pending migrations/schema readiness, starts web/worker
and verifies health plus the non-mutating cookie/CSRF runtime check, and reports
the actual running image ID/source label. Images without a full source label are
rejected. It never runs `db:prepare`, demonstrations or seeds at startup.
Rails/PostgreSQL migration advisory locks plus a per-project local operator lock
prevent concurrent releases. Failures return nonzero and leave writers stopped;
inspect logs, preserve volumes, and use the recovery procedure before retrying.

Create the real organization/accounts deliberately using existing signup,
activation and membership workflows. Known legacy installations may use the
existing `property:bootstrap_manager` or `patient:bootstrap_administrator` tasks
only for an explicitly identified existing authorized identity/account. They do not
create fictional accounts or infer permissions. Use `docker compose ... run --rm
web ./bin/rails TASK` with this instance's env/Compose flags; never reset or reseed.
Configure public website IDs after the corresponding records exist, then restart
only this instance. A missing configured public record returns 404, never another
organization's data.

Open `http://localhost:3000`, `http://localhost:3001`, `http://localhost:3002` with
configured ports. Over SSH, use port forwarding if reviewing from another computer;
`localhost` refers to the browser's machine. Keep the server ports loopback-only.

## 5. Existing instance updates and routine operations

Pull only the approved revision, select/build its new immutable image, then:

```bash
./deploy/pilot/deploy.sh /etc/smart-suite/ORGANIZATION-inventory/instance.env --update --backup-dir /var/backups/smart-suite/NEW-inventory-release
./deploy/pilot/deploy.sh /etc/smart-suite/ORGANIZATION-property/instance.env --update --websites --backup-dir /var/backups/smart-suite/NEW-property-release
./deploy/pilot/deploy.sh /etc/smart-suite/ORGANIZATION-patient/instance.env --update --websites --backup-dir /var/backups/smart-suite/NEW-patient-release
```

Add `--build` for a new source build, once per image. Alternatively `--image
smart-suite:EXACT_TAG` selects a preloaded immutable image without editing the
instance file; persist that selection externally for future operations. The update
quiesces web/worker, verifies a matched backup, migrates and restarts only the chosen
project. Before admission, check its existing sign-in, permissions and key workflows.

```bash
ENV_FILE=/etc/smart-suite/ORGANIZATION-property/instance.env
./deploy/pilot/deploy.sh "$ENV_FILE" --status --websites
./deploy/pilot/deploy.sh "$ENV_FILE" --logs --websites
./deploy/pilot/deploy.sh "$ENV_FILE" --stop --websites
./deploy/pilot/deploy.sh "$ENV_FILE" --start --websites
./deploy/pilot/deploy.sh "$ENV_FILE" --restart --websites
./deploy/pilot/deploy.sh "$ENV_FILE" --migrate --websites --backup-dir /var/backups/smart-suite/NEW-pre-migration
# --migrate remains stopped: inspect results, then explicitly --start.
```

`--stop` retains all volumes. Start refuses pending migrations. Logs may contain
private request metadata: do not share raw logs. `--status`/`--logs` do not mutate
services. Other operations fail if a concurrent operation holds the project lock.

## 6. Backup, restore and rollback

Backup and migration operations first quiesce writers and wait for PostgreSQL,
including when the instance was fully stopped. The backup starts the existing
database container without recreating it or switching its image. Only after a
verified backup does an update start the selected database image on its existing
volume. A nonexistent database fails instead of creating an empty backup.
Database readiness failure leaves
writers stopped and never marks an incomplete backup as complete.

```bash
./deploy/pilot/deploy.sh "$ENV_FILE" --backup /var/backups/smart-suite/NEW-backup --websites
```

This quiesces writers, dumps four databases, validates dump catalogs and attachment
archive, records current/selected images, schema and config, checks SHA256s, marks
completion, then resumes only previously running web/worker services. The backup
is private (`0700`); secrets require separate encrypted recovery material. Integrate
this exact command with the existing backup scheduler, unique destination paths,
retention, alerting and offsite services. Do not overlap operations or run separate
console/task writers during backup. The script refuses active Compose one-off
web/worker containers before quiescing the normal services. Checksums prove archive
integrity, not coordination with an out-of-band database administrator.

For an actual restore, create **another external env file with a new organization
key/project, unused port, empty volumes and matching release/master/secret keys**:

```bash
./deploy/pilot/deploy.sh /etc/smart-suite/RECOVERY-property/instance.env --restore /var/backups/smart-suite/COMPLETED-backup --websites
./deploy/pilot/deploy.sh /etc/smart-suite/RECOVERY-property/instance.env --start --websites
```

Restore verifies checksums and rejects traversal/links, nonempty databases,
attachments or active writers. It never uses drop/reset/`--clean`, schema overwrite
or migration reversals. It restores all four dumps and private files, checks schema,
then leaves writers stopped. Review queued jobs, mail destination and record/file
integrity **before** `--start`; use a controlled SMTP sink for recovery rehearsals.
Public website configuration/assets are included in website-enabled bundles but
must be installed into separately reviewed recovery paths by the operator, not
automatically overwritten. See [matched recovery details](backup_restore.md).

For image-only rollback **after explicitly establishing schema compatibility**:

```bash
./deploy/pilot/deploy.sh "$ENV_FILE" --rollback smart-suite:PREVIOUS_VERIFIED_TAG \
  --schema-compatible --backup-dir /var/backups/smart-suite/NEW-pre-rollback --websites
```

No downward migration is run. Persist the old image selection externally. The
selected older image must also support this release's operational check/health
paths. Images predating these helpers require their matched retained Compose and
operator configuration, or the isolated restore route; do not claim an arbitrary
old image is compatible based only on database version. If the
old image cannot read the current schema, restore the matched backup into a new
isolated instance, verify it, then obtain the operator's recovery-point/data-loss
and ingress-switch decision. Preserve the failed newer data and volumes.

To explicitly check production cookie/CSRF configuration without changing records,
run `./bin/rails runner deploy/pilot/runtime_check.rb` through the selected instance's
`docker compose ... run --rm web` command. Health/status alone is not browser UAT.

## 7. Public access through existing infrastructure

Change external configuration to the intended actual domain (no source rebuild):
`PILOT_LOCALHOST_HTTP=0`, `APP_HOST` exact public hostname, remove `SUITE_LOCAL_SITE`,
set `SUITE_ROOT_DOMAIN`, approved JSON mappings and HTTPS public product URLs.
Use a controlled update/restart of only the affected project. Existing localhost
sessions do not transfer; sign in afresh. Reissue hostname-bound recovery links.

Merge examples from `proxy/websites.nginx.conf.example` or the existing Nginx/
Apache examples into the **existing** ingress, never install a second proxy.
Point each exact Property hostname to that organization's loopback Property port,
each clinic hostname to its Patient port. Corporate/product pages may be explicitly
mapped on the chosen existing Property/Patient project. Inventory's existing host
routes remain unchanged. Nested property/clinic subdomains require exact SANs or
appropriate nested wildcard certificates; a root-domain wildcard alone is insufficient.
Preserve Host, overwrite untrusted forwarded headers, declare HTTPS at the trusted
proxy, and deny unassigned hosts. Keep attachments private and do not expose DB,
worker, private mounts or Compose networks. Verify public TLS and SMTP separately.

## Troubleshooting

- **Port conflict:** identify with `ss -ltnp`; select another unused `APP_PORT`.
  Never stop an unrelated listener. The script accepts only its own existing binding.
- **Wrong app/data/422 login:** check env/product/image/source and actual form/POST
  URL, Rails error and intended database. Invalid credentials legitimately return
  422. Normal native 3001/3002 databases do not contain separate fictional review
  accounts. Do not change passwords or disable CSRF to repair a host mismatch.
- **Local HTTP cookie/CSRF:** use literal `localhost`, the explicit approved profile
  and fresh pages after deployment. Secure cookies remain mandatory. Do not enable
  this profile for public domains or spoof browser Origin/forwarded headers.
- **Wrong host/404:** verify exact JSON prefix/root/IDs and approved records; unknown,
  archived or cross-organization records fail safely. No automatic hostname inference.
- **DB/secret failure:** verify mounted file paths/readability, image and dedicated
  role/four database readiness. Do not print secret values or publish PostgreSQL.
- **Migration failure:** retain backup/volumes, leave writers stopped, inspect the
  specific migration and use isolated recovery. Never reset, seed or auto-reverse.
- **Worker health:** inspect logs and DB heartbeat. Health invokes the existing
  secret adapter before Rails; a running process alone is not job execution proof.
- **Proxy/login failures:** preserve original Host/port/scheme and overwrite client
  forwarded headers. Verify trusted upstream, matching TLS hostname and secure
  cookies; do not widen host/cookie allowlists or disable origin checks.
- **Build/scan failures:** retain existing images. Check free disk/network/architecture
  and the residual security report. Findings require review, not automatic admission.


## v1.0 package and migration acceptance

The generated package contains the shared image archive, PostgreSQL archive,
`release-manifest.json`, `application-references.json`, SHA256 checksums and copies
of the operator files. Application-specific tags in `application-references.json`
all identify the same verified image ID; choose the matching alias in each instance
configuration. They do not duplicate the source or layers. Use the matching Git
checkout to build or operate; operator-file copies alone are not another build tree.
Reports and private verification evidence stay outside Git. Security admission is
pending operator review, even when local functional checks pass.

`20261230150000_create_inventory_tills` adds immutable payment/session/count
history. It must run on existing databases through the controlled update operation.
Do not attempt a down migration or invent payment methods for old receipts. A
pre-Inventory-feature backup must first be restored using its compatible older
image; then use `--update --image VERIFIED_IMAGE --backup-dir NEW_PATH` to migrate.
The restore gate correctly refuses pending migrations when using the newer image
straight against an older backup. Preserve that stopped restore and select the
compatible image/rehearsed update; never reset it to bypass the check.

Before public pilot admission, review every critical/high finding in the generated
residual vulnerability register. Stable-image/libxml2 and bundled/default-library
findings can remain even when no supported package update is available. No scan
finding is automatically accepted, suppressed or cured by network isolation.
Actual VPS operation, public DNS/TLS, live SMTP and offsite recovery are **Not Verified**.

Docker address-pool exhaustion is an operator prerequisite failure: inspect existing
networks and reserve unused private subnets using existing Docker administration.
Never prune unrelated networks or alter the Docker daemon automatically. Local
release rehearsals may preallocate labelled test networks when old retained
verification networks consume the default pool; this does not modify VPS networking.
