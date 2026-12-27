# Organization/application Docker pilot — proposed, not deployed

Feature development is frozen. This package follows the user's explicit Docker clarification: **one Compose project per organization AND application**. A project runs the existing Rails image as web + Solid Queue worker, with a dedicated PostgreSQL container and private attachment volume. It does not provision organizations automatically, move existing records, implement granular assignments or create a shared marketplace across independent databases.

The existing Dockerfile, Rails/ERB architecture, `APP_PRODUCT`, `bin/suite` development selector, domain permissions and business services remain. No VPS connection, installation, DNS/TLS edit or production deployment is authorized yet. Review [the assessment and readiness report](../../docs/pilot_deployment_preparation.md) before executing this runbook on any VPS.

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

1. **Security gate:** the legacy Ruby 3.4.4 default is affected by current upstream advisories. PILOT_RUBY_VERSION proposes 3.4.13 in the template; build/scan and full regression-test that patched image before deployment. Existing local regression results use 3.4.4 and do not approve it for production.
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
7. Start `compose up -d web worker`. Web publishes only `127.0.0.1:APP_PORT`; worker and database have no published ports. Verify `/up` using the configured Host header and check actual application entry/sign-in, not just boot health. Confirm worker registration and successful queue processing. `SOLID_QUEUE_IN_PUMA` is intentionally absent so jobs are not processed twice. Logs are per-container, rotated and restricted to operators.
8. Bootstrap the one intended organization using its existing signup workflow from an operator-only route before external users are admitted. Then apply the dedicated-vhost organization-signup denials in the proxy template. Keep invitation activation/recovery and Inventory **customer** registration available. The pilot profile also refuses the unused anonymous Active Storage direct-upload metadata endpoint; existing authenticated multipart forms remain supported. The application still supports multiple organizations; dedicated-instance placement is an operator-controlled deployment policy, not an automatic provisioning system. Co-manager invitations grant the whole existing Property workspace, not selected properties.
9. Add new vhosts to the existing proxy using its existing HTTPS/certificate renewal mechanism. Adapt the Nginx **or** Apache example, not both. Preserve other sites and ACME behavior. Syntax-test and inspect the diff before a graceful reload; no global overwrite/restart is part of this plan. Internal ports must remain inaccessible externally. Docker versions before 28 have documented localhost publication caveats; verify the existing daemon/firewall behavior. TLS must be enforced by the public proxy because Rails assumes SSL termination there.
10. Confirm external HTTPS, exact Host allowlist, host-only Secure/HttpOnly/SameSite cookies, separate keys, private Property files and Patient confidentiality, organization/tenant/patient denial cases, recovery SMTP and worker mail delivery. Do not alias attachment volumes into a public document root or enable page caching for private routes. Define the query-free Nginx log format once before the vhosts, or use the Apache inline path-only format. Proxy examples allow 110 MiB request bodies to accommodate existing Property batches of up to ten 10 MiB files; approve limits/temporary-memory capacity before use. Larger Inventory image batches must be submitted in smaller existing edit operations. Job arguments and raw blob metadata are filtered from production logs. `/up` proves application boot only; also check database/queue/storage/SMTP workflows.
11. Capture a matched backup and complete an **isolated** restore. Verify the existing IONOS backup plan includes the bundle and separately protected configuration/secrets. Record recovery time, data freshness and operator ownership. Production approval remains blocked until actual VPS/TLS/mail/backup/restore and capacity evidence is accepted. Real clinical data remains prohibited until applicable security/privacy requirements are satisfied.

## Later releases, rollback and domain change

Back up the selected project before upgrades. Stop its web/worker writers, apply reviewed backward-compatible primary migrations using the new image, then recreate only its web and worker with the new immutable image. Do not rerun the auxiliary initializer against existing schemas. Solid component schema changes need explicit reviewed migration instructions; none are introduced here. Do not use `compose down -v`, global prune, destructive database tasks or automatic `db:rollback`.

For a code-only rollback compatible with the current schema, set APP_IMAGE to the recorded prior digest and recreate web/worker. If schema compatibility is uncertain or data restoration is needed, keep the instance offline and restore a matched database/attachment/configuration bundle into a **new project**, verify it, then switch only that vhost. Restoring old data can lose later writes; obtain an explicit recovery-point decision first. Other organizations/applications and existing VPS websites remain untouched.

A later domain move changes APP_HOST, cross-app URLs, SMTP sender/domain if applicable, DNS/certificates and the corresponding proxy vhost configuration. Recreate web/worker. No application code change is needed. Old host-only sessions do not transfer to the new domain; old absolute invitation/recovery links need reissue through existing mechanisms. Do not broadly share cookies to avoid that reauthentication.
