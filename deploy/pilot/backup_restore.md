# Matched backup, recovery and rollback — operator procedure for review

No VPS operations are authorized yet. Commands below apply only to the explicitly selected organization/application project after approval. They are not a scheduled backup service, do not install an agent, and must not be run against unrelated projects. Use the helper/configuration from [the deployment runbook](README.md).

## What must be recoverable

| Component | Required copy / recovery material |
|---|---|
| PostgreSQL | Logical custom-format dump of **primary, cache, queue and cable**, from matching quiesced state. Include schema, data, sequences, constraints, functions and clinical/property/merchant history triggers. The init script recreates the application role; never use runtime superuser credentials. |
| Attachments | The complete project-specific Active Storage disk volume, matching the primary database metadata; preserve filenames/keys, bytes and permissions. Never expose this archive or volume publicly. |
| Application | Approved Git revision, immutable app image/digest, PostgreSQL major/digest and retained prior image. |
| Configuration | Per-instance non-secret environment file, reviewed proxy vhost/certificate renewal references, project/volume names and operator runbook. |
| Secrets | Separately protected, encrypted recovery copies of Rails secret/master key where used, database credentials and SMTP credentials, with recovery access independent of the VPS. Plain file-backed Compose secrets are not encrypted backups. |
| Operations | Existing IONOS backup-plan identifier, encryption/recovery access, retention, last successful recovery exercise, owner and agreed RPO/RTO. An agent success notification is not proof of PostgreSQL + blob consistency. |

**Do not copy live PostgreSQL data-directory files with ordinary tar as the logical backup.** A provider's whole-server snapshot may be useful for disaster recovery, but it is not automatically an application-consistent database/attachment restore point. The application bundle below supplements the existing service; no new paid service is proposed.

## Quiesced application bundle

Schedule the brief outage for **one selected project**. Use an existing approved backup directory with restrictive permissions, enough space and encrypted IONOS coverage. Example operator commands:

```bash
set -euo pipefail
umask 077
BACKUP_DIR=/var/backups/smart-suite/SELECTED-PROJECT/APPROVED-TIMESTAMP
test ! -e "$BACKUP_DIR"
mkdir -p "$BACKUP_DIR"
compose stop web worker
compose ps
# Confirm both web and worker are stopped and no maintenance/upload writer remains.
for database in primary cache queue cable; do
  compose exec -T db pg_dump -U postgres -d "$database" --format=custom --no-owner --no-privileges > "$BACKUP_DIR/$database.dump"
done
compose run --rm --no-deps --entrypoint tar web -C /rails/storage -czf - . > "$BACKUP_DIR/attachments.tar.gz"
compose config > "$BACKUP_DIR/compose-resolved.yml"
compose images > "$BACKUP_DIR/images.txt"
cp "$ENV_FILE" "$BACKUP_DIR/instance.env"
(cd "$BACKUP_DIR" && sha256sum *.dump attachments.tar.gz instance.env compose-resolved.yml images.txt > SHA256SUMS)
compose up -d web worker
```

Check **every** command's exit status and archive size; stop on errors and investigate before declaring success. The dedicated shell uses fail-fast settings; the dump loop is not a multi-database transaction. Do not continue to tar/start or publish an incomplete bundle after a failure. No passwords belong in process arguments or pg_dump command lines; execution as the trusted operator inside the database container uses its local administration connection. Record actual stop/resume times, image digest, configured database role and backup completion. Only publish a completion marker after checksum/archive checks pass. Do not list or store secret contents in the manifest.

Configure the **existing** IONOS plan to include completed bundles and separately encrypted configuration/secret recovery material. Confirm its exact product, encryption, retention, coverage, destination and restore behavior; no access was supplied during preparation. Proposed initial decision points: daily consistent bundles and before releases; 7 daily/4 weekly/3 monthly generations if existing quota permits; target daily-data RPO and an agreed measured RTO. These are proposals, not verified service guarantees. More frequent recovery points require an approved backup schedule/capacity policy; no PITR/WAL infrastructure is introduced here.

## Restore rehearsal into an isolated project

1. Obtain an authorized completed bundle through the existing IONOS recovery/export mechanism. Verify checksums and inspect archive paths. Keep it private. Do not restore over a live project or reuse its volumes. Record the actual source recovery point.
2. Create a **new project name, unused loopback port and fresh volumes**. Use the recorded PostgreSQL major and app image. Configure the matching app secret/master key for recoverable encrypted data; use a fresh authorized database password/SMTP configuration where required. Do not point it at a production hostname or deliver real queued emails. Restrict network access and route SMTP to an approved test sink during rehearsal.
3. Start only the new database container so its empty-volume init creates the application role and four empty databases. Confirm all four are empty before restore. Do not run application migrations, the auxiliary initializer, schema-load tasks or seeds on top of the backup.
4. For each database, run the matching restore. Substitute the actual configured application role; `APP_DATABASE_USER` is non-secret. **No --clean, --create, drop or DISABLE_DATABASE_ENVIRONMENT_CHECK is required.**

   ```bash
   for database in primary cache queue cable; do
     compose exec -T db pg_restore -U postgres --dbname "$database" --role ACTUAL_APP_DATABASE_ROLE --no-owner --no-privileges --exit-on-error --single-transaction < "$BACKUP_DIR/$database.dump"
   done
   compose run --rm --no-deps -T --entrypoint tar web -C /rails/storage -xzf - < "$BACKUP_DIR/attachments.tar.gz"
   ```

   Stop on the first error. Preserve the failed isolated target for investigation; never infer a successful restore from partial output. Avoid extracting an untrusted archive; verify it has only relative Active Storage paths and no traversal entries. Verify restored ownership/readability by the image UID 1000.
5. Verify exact row counts and representative stored values, all blob/file checksums, foreign keys, sequences, history trigger definitions and guard behavior. Authenticate afresh and test public Inventory browsing and image retrieval, Property manager/tenant own records and private lease PDF, Patient staff/own-record access and corrected observation history. Verify cross-patient/tenant/organization denial. A matching row count alone is insufficient.
6. Start the isolated web service and exercise writes using fictional records, then restart it and retrieve them again. Test the worker against the controlled mail sink, inspect pending/retry state and ensure no duplicate stock/receipt effects. Do not start a restored worker against live SMTP without reviewing pending jobs; recovery may replay external email even though database state is consistent.
7. Record adapter/server/client versions, backup and restore duration, counts/checksums, functional/auth checks, RPO/RTO achieved and failures. Download/restore through IONOS must be separately witnessed on the authorized infrastructure. The actual Docker/PostgreSQL 17.12 and production-image rehearsal is now recorded in [the final verification report](../../docs/pilot_deployment_preparation.md#11-final-production-image-verification--27-december-2026). It does not certify the provider's recovery service.

## Rollback

- For unchanged/backward-compatible schemas, restore the recorded previous app image in that project and recreate only web/worker. Keep database and attachment volumes. Do not restore stale data for a code-only rollback.
- If the previous code cannot read the migrated schema, leave the affected project offline. Restore the matched backup to a **new** isolated project, verify it, obtain the explicit recovery-point/data-loss decision, then change only its proxy upstream. Never automatically reverse migrations or merge old/new financial/clinical histories.
- Preserve the failed/newer database and attachments until the recovery decision and retention policy authorize disposal. Never run `docker compose down -v` or global prune as a rollback shortcut.

## Optional Property/Patient website configuration

When the existing deployment helper is invoked with `--websites`, its matched
backup additionally contains `websites.json`, `website-assets.tar.gz` and the shared
`SHA256SUMS` inventory. These are explicitly published information, kept separate
from the private Active Storage archive. Verify the checksum inventory before use.
Restore the website JSON to the operator-controlled `PUBLIC_WEBSITES_FILE` and
extract the public-image archive into a new reviewed directory selected by
`PUBLIC_WEBSITE_ASSETS_DIR`; preserve readability for the container UID 1000.
Do not overwrite the live configuration or extract over unrelated directories.
Restore a matching environment/root domain/proxy allowlist and use the optional
Compose overlay as documented in the existing runbook. No database migration,
private-attachment change or role grant is needed for these public files.
An image predating the hostname implementation cannot provide these websites;
keep the prior configuration alongside that image for a presentation rollback.
The VPS, DNS, HTTPS and offsite recovery steps remain unverified locally.

## Current standard operator commands

The [single deployment handbook](README.md) and executable `deploy.sh` now provide
`--backup`, `--restore`, `--migrate`, `--rollback`, lifecycle and status/log operations.
Use those commands rather than maintaining another deployment system. Restore is
restricted to empty isolated volumes, checks all bundle checksums, rejects archive
traversal/links, restores all four databases and private attachments, checks schema,
and leaves writers stopped for job/SMTP review. Secrets still require independent
encrypted recovery; they are not copied into the ordinary application bundle.
Current local results and exact image/source references are recorded in the generated
`tmp/final-release/package/` manifest/report, not the historical image paragraphs above.
The localhost profile was explicitly approved for literal localhost HTTP with secure
cookies and mandatory CSRF; public-domain operation retains HTTPS. Actual provider
recovery, public ingress and offsite recovery remain separate unverified gates.

## Frozen v1.0 migration boundary

Migration `20261230150000_create_inventory_tills` is additive and intentionally
irreversible. Never run a downward migration to remove payment or till history.
An older image is usable only after an explicit schema-compatibility rehearsal;
otherwise restore the matched pre-migration databases and attachments into another
project and obtain an operator recovery-point/ingress decision. Preserve the newer
volumes. Inventory remains one shared marketplace deployment, not one database per
merchant; Property and Patient retain one instance per organization/application.
