# Organization/application Docker pilot — locally verified, not deployed

Feature development is frozen. This package follows the user's explicit Docker clarification: **one Compose project per organization AND application**. A project runs the existing Rails image as web + Solid Queue worker, with a dedicated PostgreSQL container and private attachment volume. It does not provision organizations automatically, move existing records, implement granular assignments or create a shared marketplace across independent databases.

The existing Dockerfile, Rails/ERB architecture, `APP_PRODUCT`, `bin/suite` development selector, domain permissions and business services remain. No VPS connection, installation, DNS/TLS edit or production deployment is authorized yet. Review [the assessment and readiness report](../../docs/pilot_deployment_preparation.md) before executing this runbook on any VPS.

See [the final acceptance register](../../docs/acceptance_review_register.md) for actual page/role/browser coverage and its explicit functional/security limitations.

## Files and instance matrix

- `compose.yml`: reusable project, network, volume, secret and process isolation.
- `instance.env.example`: **non-secret** environment template, copied outside the repository.
- `postgres/10-create-app-databases.sh`: empty-volume PostgreSQL bootstrap, non-superuser application role, primary/cache/queue/cable databases.
- `initialize_auxiliary.rb`: one-time schema installation **only when all auxiliary databases are empty**; no primary schema loading, seed execution or disabled Rails environment guard.
- `proxy/*.example`: requirements/templates to merge into new vhosts on the existing proxy, not replacement server configurations.
- [Backup and restore](backup_restore.md): consistent database + attachment bundles, isolated recovery and rollback.

| Organization | Product | External hostname (configuration only) | Proposed unused loopback port |
|---|---|---|---|
| First pilot organization | inventory | inventory.<temporary-domain> | 3100 |
| First pilot organization | property | property.<temporary-domain> | 3101 |
| First pilot organization | patient | patient.<temporary-domain> | 3102 |

Additional organizations require distinct `ORGANIZATION_KEY`, project, secret files, port and approved hostname/routing. For example, `fictional-alpha-property` and `fictional-beta-property` have different containers, PostgreSQL clusters, networks and volumes. A project name is not an application identity or invitation permission. Never reuse another project's secret directory, externally named volume or database. No `container_name`, host networking, Docker socket mount, public database port or shared external network is configured.

## Prepare configuration and secrets (after infrastructure approval)

1. Use an immutable, reviewed application revision in a clean checkout/archive. **Do not build from the current dirty workspace**: its pre-existing `db/schema.rb` diff belongs to other work. Build one image from committed source and reuse it across projects; do not copy runtime data into images.
2. Copy `instance.env.example` to an external, access-controlled instance directory. Set product, organization key, exact hostname, unused port, immutable image tag/digest, PILOT_RUBY_VERSION, existing SMTP details and cross-app URLs. Configure each of the three applications independently. The example `.invalid` hostname and REPLACE values are deliberately not deployable.
3. Generate independent high-entropy PostgreSQL administrator password, application database password and `SECRET_KEY_BASE` for **every project**. Generate at least 64 random bytes for the Rails key. Use existing approved secret-management tools; never paste secrets into Compose YAML, Git, command-line arguments, logs, tickets or the report.
4. Mount secrets from the external paths in the environment file. `rails_master_key` is an empty file if encrypted credentials are not used; otherwise use the matching release key. `smtp_password` may be empty only for an explicitly authorized no-auth SMTP relay. If SMTP_USERNAME is set, a password is required. Do not configure payment provider secrets for this pilot.
5. Compose file-backed secrets are host files, **not an encrypted secret vault**. On Linux keep the containing secret directory root-owned and mode 0700. Files must be readable by the container's unprivileged UID 1000; one option is mode 0444 inside that inaccessible host directory. Verify the actual bind-mount permissions on the chosen VPS. Compose file secrets do not reliably remap file uid/gid. Access to Docker or root can access secrets; restrict both. Protect the secret directory through the existing encrypted backup mechanism with separately retained recovery material.
6. Set PostgreSQL image to a reviewed **17** image/digest. Do not change its major version against an existing volume. The template uses 17-bookworm as a version-family example; pin the approved digest before pilot start. No S3, new backup service, Redis or new proxy is required.

In a dedicated operator shell define a helper; placeholders are not executable deployment approval:

```bash
ENV_FILE=/etc/smart-suite/ORGANIZATION-PRODUCT/instance.env
COMPOSE_FILE=/path/to/clean-reviewed-release/deploy/pilot/compose.yml
compose() { docker compose --env-file "$ENV_FILE" -f "$COMPOSE_FILE" "$@"; }
compose config --quiet
```

Inspect the resolved project name, host/port, networks, volume names and secret **paths** before continuing. Do not run a remote Docker context unintentionally. Confirm the intended VPS Docker context explicitly once connection details and authorization have been supplied. Current preparation uses only the local Unix socket.

## Initial deployment sequence (for review)

1. **Security gate:** see [the final per-finding review](../../docs/pilot_deployment_preparation.md#13-accepted-staging-interface--final-release-security-review) for pending risk decisions. the required pilot Ruby build argument is **3.4.13** (always use Compose/the wrapper or pass it explicitly). The final application source passed 585 SQLite / 591 PostgreSQL examples and all three production-image/worker/recovery rehearsals. Thruster is patched to 0.1.30. Scans still report upstream OS/default-gem findings; read the explicit assessment and acceptance boundary in [the final report](../../docs/pilot_deployment_preparation.md#11-final-production-image-verification--27-december-2026). Do not deploy the older 3.4.4 runtime or treat a successful build as a clean security scan.
2. Inventory existing sites, listeners, Docker projects/volumes, proxy configs, certificates, firewall, free disk/RAM and backup agent. Obtain approval for the selected unused ports and new vhosts. Never use global Docker cleanup, replace an existing service or modify an unrelated volume.
3. Record the approved release, image digest, each instance's non-secret configuration and rollback image. In a clean source checkout, `compose build web`; verify runtime Ruby/gems, asset precompilation and image vulnerability results. Transfer/load the image through the existing mechanism if build capacity is limited. No registry purchase is necessary.
4. Start only this project's database: `compose up -d db`. Wait for its health check and inspect bootstrap success. The init script creates four databases and a non-superuser/non-createdb application role only on a new volume. If initialization fails partway, stop and investigate that new volume; do not retry against or delete an existing production volume blindly. App runtime never receives the PostgreSQL administrator secret.
5. On a **new instance with three empty auxiliary databases**, run:

   ```bash
   compose run --rm --no-deps web ./bin/rails runner deploy/pilot/initialize_auxiliary.rb
   compose run --rm --no-deps web ./bin/rails db:migrate:primary
   compose run --rm --no-deps web ./bin/rails db:migrate:status:primary
   ```

   The primary runs the complete migration chain. Neither `db:prepare`, `db:setup`, `db:seed` nor `db:schema:load` is part of this procedure. Rails' general schema-load protection is not disabled. The pilot entrypoint refuses missing settings and never migrates/seeds on web or worker startup. The existing non-pilot Docker startup is unchanged.
6. Confirm all four effective adapters are PostgreSQL and that new primary User/Account counts are zero. **Never import UAT/development databases or run demo seeds.** Existing imported production data requires a separate, explicitly reviewed preservation/mapping decision; do not delete it or infer organization ownership.
7. Start `compose up -d --no-build --pull never web worker`. Web publishes only `127.0.0.1:APP_PORT`; worker and database have no published ports. Verify `/up` using the configured Host header and check actual application entry/sign-in, not just boot health. Confirm worker registration and successful queue processing. `SOLID_QUEUE_IN_PUMA` is intentionally absent so jobs are not processed twice. Logs are per-container, rotated and restricted to operators.
8. Bootstrap the one intended organization using its existing signup workflow from an operator-only route before external users are admitted. Then apply the dedicated-vhost organization-signup denials in the proxy template. Keep invitation activation/recovery and Inventory **customer** registration available. The pilot profile also refuses the unused anonymous Active Storage direct-upload metadata endpoint; existing authenticated multipart forms remain supported. The application still supports multiple organizations; dedicated-instance placement is an operator-controlled deployment policy, not an automatic provisioning system. Co-manager invitations grant the whole existing Property workspace, not selected properties.
9. Add new vhosts to the existing proxy using its existing HTTPS/certificate renewal mechanism. Adapt the Nginx **or** Apache example, not both. Preserve other sites and ACME behavior. Syntax-test and inspect the diff before a graceful reload; no global overwrite/restart is part of this plan. Internal ports must remain inaccessible externally. Docker versions before 28 have documented localhost publication caveats; verify the existing daemon/firewall behavior. TLS must be enforced by the public proxy because Rails assumes SSL termination there.
10. Confirm external HTTPS, exact Host allowlist, host-only Secure/HttpOnly/SameSite cookies, separate keys, private Property files and Patient confidentiality, organization/tenant/patient denial cases, recovery SMTP and worker mail delivery. Do not alias attachment volumes into a public document root or enable page caching for private routes. Define the query-free Nginx log format once before the vhosts, or use the Apache inline path-only format. Proxy examples allow 110 MiB request bodies to accommodate existing Property batches of up to ten 10 MiB files; approve limits/temporary-memory capacity before use. Larger Inventory image batches must be submitted in smaller existing edit operations. Job arguments and raw blob metadata are filtered from production logs. `/up` proves application boot only; also check database/queue/storage/SMTP workflows.
11. Capture a matched backup and complete an **isolated** restore. Verify the existing IONOS backup plan includes the bundle and separately protected configuration/secrets. Record recovery time, data freshness and operator ownership. Production approval remains blocked until actual VPS/TLS/mail/backup/restore and capacity evidence is accepted. Real clinical data remains prohibited until applicable security/privacy requirements are satisfied.

## Later releases, rollback and domain change

Back up the selected project before upgrades. Stop its web/worker writers, apply reviewed backward-compatible primary migrations using the new image, then recreate only its web and worker with the new immutable image. Do not rerun the auxiliary initializer against existing schemas. Solid component schema changes need explicit reviewed migration instructions; none are introduced here. Do not use `compose down -v`, global prune, destructive database tasks or automatic `db:rollback`.

For a code-only rollback compatible with the current schema, set APP_IMAGE to the recorded prior digest and recreate web/worker. If schema compatibility is uncertain or data restoration is needed, keep the instance offline and restore a matched database/attachment/configuration bundle into a **new project**, verify it, then switch only that vhost. Restoring old data can lose later writes; obtain an explicit recovery-point decision first. Other organizations/applications and existing VPS websites remain untouched.

A later domain move changes APP_HOST, cross-app URLs, SMTP sender/domain if applicable, DNS/certificates and the corresponding proxy vhost configuration. Recreate web/worker. No application code change is needed. Old host-only sessions do not transfer to the new domain; old absolute invitation/recovery links need reissue through existing mechanisms. Do not broadly share cookies to avoid that reauthentication.

## Verified production image and exact build/transfer commands

The tested **linux/amd64** image is `smart-suite:79ae084-ruby3.4.13`, built from clean committed `main` at `79ae084c031be92769cf220d687aecc0ca53de9a`. Runtime: Ruby 3.4.13; Thruster 0.1.30. Local Docker image/config digest: **`sha256:e605afaa56e9e34ed68ce7cf2846766176cfe38aca3799ea5fab92ed6eb40de2`**. This is a local image ID, **not a registry pull/manifest reference**; do not write `smart-suite@<image-ID>`. No registry publication is required for the archive workflow.

The verified archive is `smart-suite-79ae084-ruby3.4.13-amd64.tar.gz` (**193,950,006 bytes**), SHA-256 **`fd5e594c789f1f41f9c0f95433b89117f55aef1ab36512ad7d29c22b11b9099e`**. Its matching `.sha256` file uses the portable archive basename. The local archive directory is `tmp/final-mvp`; screenshot evidence remains `tmp/acceptance-review` in the original verification checkout; these generated artifacts and all fictional data are excluded from Git. Transfer only the application image, checksum and reviewed source/configuration, **never the rehearsal databases, volumes, backups or secrets**.

To reproduce a **new candidate** from the reviewed source in a new clean directory (not the dirty working tree):

```bash
set -euo pipefail
VERIFIED_COMMIT=79ae084c031be92769cf220d687aecc0ca53de9a
# In a fresh authorized checkout; do not change another working checkout.
git checkout --detach "$VERIFIED_COMMIT"
test -z "$(git status --porcelain)"
df -h .
docker buildx build --pull --platform linux/amd64 \
  --build-arg RUBY_VERSION=3.4.13 \
  --label "org.opencontainers.image.revision=$VERIFIED_COMMIT" \
  --label org.opencontainers.image.source=https://github.com/StealthyScripter/smart-inventory-system \
  --tag smart-suite:79ae084-ruby3.4.13-candidate --load \
  --metadata-file /tmp/smart-suite-build-metadata.json .
docker image inspect smart-suite:79ae084-ruby3.4.13-candidate \
  --format '{{.Id}} {{index .Config.Labels "org.opencontainers.image.revision"}}'
```

Rebuilding later can produce a different image because base packages and build metadata change. Scan and test that candidate; it does not inherit this release's verification merely by using the same source or tag. The recorded Ruby base index was `ruby:3.4.13-slim@sha256:99bc83f8c9df265e93b92afda71c3a01af9e826b51208383c48619c1e57ef109`. The verified PostgreSQL 17.12 image is pinned in the environment template.

For the GitHub pull/server-build path use the [single-command wrapper](#pull-from-github-and-run-the-selected-instance). A build on another host is a new candidate; it does not inherit this archive checksum.

The shortest path to the **exact tested image** is to transfer its archive/checksum using the existing authorized transfer mechanism. On the VPS **only after separate access/deployment approval**, in their staging directory:

```bash
set -euo pipefail
sha256sum -c smart-suite-79ae084-ruby3.4.13-amd64.tar.gz.sha256
docker load --input smart-suite-79ae084-ruby3.4.13-amd64.tar.gz
test "$(docker image inspect smart-suite:79ae084-ruby3.4.13 --format '{{.Id}}')" = \
  sha256:e605afaa56e9e34ed68ce7cf2846766176cfe38aca3799ea5fab92ed6eb40de2
docker pull postgres:17-bookworm@sha256:b05ed042e6779f57c6a9b67eb475035c254a7ac8b6dfb1280491aa5bd83da3b8
```

Use the existing reviewed `deploy/pilot` files from `main`; the later verification-report/template commit changes no runtime application logic. Confirm `uname -m` is x86_64/amd64; another architecture requires its own image and verification.

## Per-instance environment and startup

Repeat this for each product with its **own** organization/application directory. These commands are instructions, not permission to operate the VPS. Fill the external instance file with the approved organization key, product, exact subdomain, unused loopback port, SMTP settings, sender and absolute secret-file paths. The `.invalid` hostname and SMTP placeholders intentionally cannot serve a real deployment.

In an authorized dedicated operator shell, with appropriate existing filesystem permissions:

```bash
set -euo pipefail
INSTANCE_DIR=/etc/smart-suite/APPROVED-ORGANIZATION-inventory
ENV_FILE="$INSTANCE_DIR/instance.env"
# Create only a NEW instance; refuse configuration or secret overwrite.
test ! -e "$INSTANCE_DIR"
install -d -m 0700 "$INSTANCE_DIR/secrets"
install -m 0600 deploy/pilot/instance.env.example "$ENV_FILE"
umask 077
for name in db_admin_password app_db_password secret_key_base; do
  openssl rand -hex 64 > "$INSTANCE_DIR/secrets/$name"
  chmod 0444 "$INSTANCE_DIR/secrets/$name"
done
# Provision rails_master_key and smtp_password through the existing secure
# operator mechanism. Only the Rails key may be empty when credentials are unused;
# SMTP password may be empty solely for an authorized no-auth relay.
# Edit the NON-SECRET instance.env; do not put passwords into it.
COMPOSE_FILE=/path/to/reviewed-release/deploy/pilot/compose.yml
compose() { docker compose --env-file "$ENV_FILE" -f "$COMPOSE_FILE" "$@"; }
compose config --quiet
compose up -d --wait db
compose run --rm --no-deps web ./bin/rails runner deploy/pilot/initialize_auxiliary.rb
compose run --rm --no-deps web ./bin/rails db:migrate:primary
compose run --rm --no-deps web ./bin/rails db:migrate:status:primary
compose up -d --wait --no-build --pull never web worker
compose ps
# Substitute that instance's configured values; this is an INTERNAL check.
curl --fail --header 'Host: inventory.APPROVED-DOMAIN' http://127.0.0.1:3100/up
```

Ensure all five secret files exist and are readable by their intended container UID before startup. Parent directory permissions remain restrictive. Use property/patient and 3101/3102 only after verifying those ports are unused; generate entirely new secrets for each. Web uses three threads; worker uses a five-connection pool for three job threads plus Solid Queue overhead. Worker and database publish no ports. This sequence was exercised with the actual image against new empty volumes. Never rerun the auxiliary initializer on an existing instance or seed any pilot installation.

Create the intended organization's first authorized identity using its existing signup flow under operator-only access. Apply the dedicated-instance signup denials afterwards; preserve Inventory customer signup and existing invitation/recovery paths. Configure DNS A/AAAA records for each approved subdomain, then merge the **existing** Nginx or Apache template into new vhosts on the VPS's current proxy. Preserve its certificate/ACME mechanism and other sites. Syntax-test (`nginx -t` or `apachectl configtest`) and gracefully reload only the actual proxy after reviewing the diff. Publish only HTTPS/HTTP on the proxy, never application/DB/worker ports. Verify external HTTPS, certificate renewal, Host/scheme forwarding, cookies, private files and real SMTP after infrastructure approval; local loopback checks do not verify those external services.

## Exact update and rollback sequence

Use the same `compose` helper and immutable approved image. Take and validate the matched backup described in [backup_restore.md](backup_restore.md) **before** changing this selected project. Retain the currently verified image and configuration. After loading/scanning/testing the next image, update only APP_IMAGE/PILOT_RUBY_VERSION in the selected external environment file:

```bash
set -euo pipefail
compose stop web worker
compose run --rm --no-deps web ./bin/rails db:migrate:primary
compose run --rm --no-deps web ./bin/rails db:migrate:status:primary
compose up -d --wait --no-build --pull never web worker
compose ps
# Then verify /up, sign-in, a domain workflow, worker completion and private files.
```

For a code-only rollback compatible with the current schema, restore that instance's recorded **security-reviewed** prior APP_IMAGE and recreate only web/worker with the same final `compose up` command; retain volumes. Do not roll back to the vulnerable Thruster/Ruby candidates from this rehearsal. If schema compatibility is uncertain, keep the instance offline and follow the matched restore procedure into a new project, verify it, then switch only its proxy upstream after an explicit recovery-point decision. Never use db:rollback, `down -v`, global prune or data overwrites as a shortcut. The prior image must be retained and verified separately for each later release.

## Final VPS preflight — before separately authorized staging deployment

Use [the final security/timezone review](../../docs/pilot_deployment_preparation.md#13-accepted-staging-interface--final-release-security-review) and its per-finding register. Interface acceptance is recorded; security exceptions are not automatically accepted. The current image was rebuilt; earlier image references are historical.

- **Security and timezone:** record the operator's residual-risk decision, permitted staging data/access and review date. Property and Patient requests display **Africa/Nairobi (EAT)** by default and store timestamps in UTC. Existing organization timezone is honored if present; no new timezone selector or configuration system was added.
- **Docker/OS:** identify the IONOS distribution/release and existing Docker context. Verify `docker version`, `docker compose version`, `docker info` and `docker context show`. Use the existing installation if suitable. If absent, follow the [official Engine installation instructions for that exact distribution](https://docs.docker.com/engine/install/); do not blindly run a remote convenience script, remove packages, replace services or add Docker-group access. Installation on the VPS requires separate authorization.
- **CPU/RAM/disk:** run `uname -m`, `free -h`, `df -h`, `docker system df`. This archive requires **x86_64/amd64**; ARM is unverified. Plan 2–4 vCPU, **about 8 GiB available RAM**, plus existing-service/OS overhead, **30–50 GiB free disk** plus existing services, uploads, retained images and backups. Disk pressure is not permission to prune volumes/images.
- **Existing services/ports:** inspect `systemctl --type=service --state=running`, `ss -lntup`, `docker ps -a`, proxy vhosts and current backups without printing secret environments. Confirm proposed 3100/3101/3102 are unused. Never expose them externally; PostgreSQL/worker have no published ports.
- **Subdomains/HTTPS:** confirm organization/product hostname matrix, DNS A/AAAA, existing proxy ownership, valid certificates and renewal. Add reviewed vhosts to the existing proxy, syntax-test before graceful reload; preserve other sites and ACME. Forward exact Host and HTTPS scheme; no authenticated cache or public attachment alias.
- **Firewall:** permit only required HTTP/HTTPS and restricted administrative access under the existing policy; verify IPv4/IPv6 and IONOS rules. No DB/application/worker port exposure. Actual external checks remain unverified.
- **Secrets:** five external per-project files with restrictive parent permissions, unique Rails/DB secrets, matching optional master key, verified UID1000 read access; no values in Git/logs/command arguments. Docker/root operators can read file-backed secrets.
- **SMTP:** confirm authorized relay/sender/domain/TLS, credentials and outbound port policy. After authorization, verify actual queued delivery and password recovery with controlled recipients; local tests did not deliver real mail.
- **Offsite backups:** confirm existing IONOS plan coverage, encryption, independent recovery access, retention/quota and agreed RPO/RTO. Include matched four-database/attachment bundles and separately protected secrets. Witness an offsite restore before real-data admission.
- **Rollout/rollback:** record app image ID, PG manifest, source revision and environment paths; verify archive SHA256. Execute the existing per-instance initialization/start sequence only on new volumes; never seed. Retain the matched backup and previous reviewed image. Schema-incompatible rollback uses a new recovery project and explicit recovery-point decision.

No live deployment is included in this release preparation. Repeat the existing per-instance commands independently for Inventory, Property and Patient; never share their secrets, databases or attachment volumes.

## Pull from GitHub and run the selected instance

The operator runs this **on the server**; the script never logs into a VPS, installs Docker, changes DNS/proxy/firewall rules or creates account data. Configure Docker Compose, the existing reverse proxy, an external `instance.env` and its five independent secret files once, as described above. Keep the checkout clean and runtime files outside Git. Obtain the verified image/archive separately; images, databases and secrets do not belong in GitHub.

After pulling the approved release, first installation of a **new empty project** is one command:

```bash
git pull --ff-only
./deploy/pilot/deploy.sh /etc/smart-suite/ORGANIZATION-property/instance.env --initialize
# Or build from the clean checkout first, when that image tag is not already loaded:
# ./deploy/pilot/deploy.sh /etc/smart-suite/ORGANIZATION-property/instance.env --initialize --build
```

Repeat with the separate patient instance file. Existing Inventory can use the same packaging without changing its application. The default command requires the configured `APP_IMAGE` to be loaded locally. If building on the server instead, add `--build` after selecting a new immutable candidate tag in `instance.env`. A server rebuild is a new candidate: scan and verify it before admitting real data; it does not inherit the archive's image checksum. The script refuses to overwrite an existing image tag. Building needs additional RAM and disk beyond runtime requirements.

For a subsequent update, load the reviewed image, set the selected instance's `APP_IMAGE`, then use a **new, private backup destination**:

```bash
git pull --ff-only
./deploy/pilot/deploy.sh /etc/smart-suite/ORGANIZATION-property/instance.env \
  --backup-dir /var/backups/smart-suite/ORGANIZATION-property/RELEASE-TIMESTAMP
```

The update command stops only this project's web/worker, dumps all four databases, archives attachments, verifies backup checksums, migrates the primary database and starts web/worker with health checks. A failure after stopping leaves it stopped for investigation. It never deletes volumes or reverses migrations. Back up the previous non-secret environment file **before changing APP_IMAGE**, retaining the previous image reference for rollback; the script also records the currently running images. Protect and copy completed bundles offsite through the existing backup arrangement. Review [backup/restore and rollback](backup_restore.md) before the first update. First-time initialization must not be used for updates or recovery; the auxiliary initializer intentionally refuses existing data.

No server installation or deployment has been performed by providing this command.

## Approved public websites and hostnames (optional Property/Patient overlay)

This extends this runbook; it does not replace the existing installation, migration,
backup or rollback procedures. Inventory uses the original configuration unchanged.
The previous image `smart-suite:79ae084-ruby3.4.13` does **not** include this interface
or hostname implementation. Do not deploy that image expecting these changes.
Build and verify an image from the final interface source before production use.
No VPS, DNS, external HTTPS, SMTP or offsite recovery verification is implied.

Keep one existing Compose project/database/worker/private attachment volume per
organization **and** application. Multiple properties of the same organization can
share its Property project, with a separate explicit hostname/property mapping for
each. Never provision a database or Compose project per rental unit.

1. Copy `property-websites.example.json` or `patient-websites.example.json` to an
   operator-controlled file outside the checkout. Replace **every** example name,
   contact detail and numeric ID with verified values. Use IDs from that instance's
   existing database; never infer ownership from a name/address/email. All mapped
   property IDs must belong to the specified active account and be unarchived.
   A clinic mapping selects its existing active account. Include only that
   installation's organizations. No migration or automatic provisioning occurs.
2. Only explicitly approved text in the `public` object is rendered publicly.
   Private property/account names, occupancy, unit rent, tenants, clinical records,
   notes and attachments are not fallback website content. Supported public keys:
   `name`, `headline`, `introduction`, `location`, `email`, `telephone`, `hours`
   (array), `amenities` (array), `services` (array), `photograph`, `photograph_alt`.
   No public availability publishing or unauthenticated inquiry submission exists;
   the template uses configured contact links rather than pretending to submit.
3. Create a separate directory for **approved public images only**. A photograph
   is explicitly configured as `/suite-public/filename.png` (also jpg/jpeg/webp).
   Put that filename in the directory, readable by the existing container UID 1000.
   Images are served only on the website whose configuration names that exact path.
   Never use private attachment storage, symlinks to it or signed blob URLs.
   Prototype images and fictional data are not production defaults.
4. Add to the existing installation environment file:

   ```dotenv
   SUITE_ROOT_DOMAIN=pilot.example.com
   PUBLIC_WEBSITES_FILE=/opt/smartsuite/config/property-websites.json
   PUBLIC_WEBSITE_ASSETS_DIR=/opt/smartsuite/website-assets/property
   PROPERTY_APP_URL=https://smartproperty.pilot.example.com/
   PATIENT_APP_URL=https://smartpatient.pilot.example.com/
   ```

   `@` means the configured root domain; prefixes such as `smartproperty` and
   `property-one.smartproperty` are appended to it. A later domain change requires
   environment/reverse-proxy/DNS/certificate changes and a web restart, not data
   rewrites. Unknown/unassigned hosts fail closed. Keep `APP_HOST` set to a mapped
   canonical hostname for existing health checks and mail links. Mail recovery
   still uses that canonical hostname; verify it for each installation.
5. Validate the composed configuration, using the same environment/project as
   this runbook. These commands are for the operator; they have not been run on
   the VPS:

   ```bash
   ENV_FILE=/absolute/path/to/the-existing-organization-application.env
   docker compose --env-file "$ENV_FILE" -f deploy/pilot/compose.yml -f deploy/pilot/websites.compose.yml config --quiet
   # Load/pull the newly verified image and initialize its databases using the
   # existing explicit bootstrap/migration steps above; never seed/reset.
   docker compose --env-file "$ENV_FILE" -f deploy/pilot/compose.yml -f deploy/pilot/websites.compose.yml run --rm web bin/rails db:migrate
   docker compose --env-file "$ENV_FILE" -f deploy/pilot/compose.yml -f deploy/pilot/websites.compose.yml up -d web worker
   ```

6. Extend the **existing** reverse proxy with exact `server_name` hostnames routed
   to that project's existing loopback web port. Corporate and software hosts can
   be mapped to an existing Property/Patient web instance; this requires no new
   infrastructure. Each organization/property host goes only to its intended
   project. Preserve `Host` and set trusted `X-Forwarded-Proto`/forwarded headers
   in the proxy. Discard client-supplied forwarded host/protocol headers. Do not
   publish DB or worker ports. Keep default/unassigned proxy hosts closed.
   Obtain HTTPS certificates explicitly covering every assigned hostname; a
   `*.example.com` certificate does not cover `property.smartproperty.example.com`.
   No live DNS/certificates/proxy configuration has been changed by this task.
7. Verify corporate/software/organization root pages, sign-in/sign-out, a denied
   cross-organization record, unknown hosts, public photo scoping, private document
   denial, secure host-only cookies, health checks and canonical password-reset
   mail links after installation. Product software pages are separate from
   organization advertising. Existing authorized managers still see all their
   organization's properties; the public property mapping does not grant access
   or create a new granular property-assignment system.

Back up the website JSON and explicitly published image directory **in addition**
to the existing PostgreSQL/private attachment backups. Restore them before a web
restart. Keep their paths/read permissions stable. For rollback, pin the previous
verified image and use its compatible environment/Compose files; the old image
ignores the new routing configuration and cannot provide these websites. The
existing database/attachment restoration procedure remains authoritative. Do not
undo business data or migrations merely to roll back presentation files.

The existing operator helper accepts an explicit `--websites` switch. Its default
Inventory invocation is unchanged and rejects this switch for Inventory. After
pulling the verified committed source, reviewing the image and configuring the
external environment/JSON/image directory, the exact operator commands are:

```bash
# Existing installation: use a NEW backup directory for this update.
./deploy/pilot/deploy.sh /absolute/path/property-instance.env --websites --backup-dir /absolute/new/backup-directory --build
# New empty installation only (existing auxiliary initializer is empty-only):
./deploy/pilot/deploy.sh /absolute/path/patient-instance.env --websites --initialize --build
```

`APP_IMAGE` must be a new immutable candidate tag when using `--build`; the helper
requires a clean committed checkout and refuses to overwrite an existing image.
Omit `--build` when loading an independently verified image of that exact source.
These commands are supplied for later operator execution; no live deployment has
been performed. Website updates made through this switch include the approved
JSON and public-image directory in the helper's backup bundle with separate
`WEBSITE_SHA256SUMS`. The existing database/private-attachment steps are unchanged.
