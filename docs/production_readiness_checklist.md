Current compatible security-follow-up verification is recorded in `tmp/v1-security-followup/package/`.
The previous packages remain preserved at `tmp/v1-security-release/package/` and
`tmp/v1-pilot-release/package/`. Application functionality, authorization and schema
remain frozen. The operator selected vendor-supported builds and retained
vendor-unpatched blockers; public deployment is still blocked, not risk-approved.

# Pilot production readiness checklist

Current v1.0 feature baseline: `bcfad035bd94fbbd5db10ed2e026bc688edf9868`.
The current image/source manifest, verification report and residual findings are
generated under `tmp/v1-security-followup/package/`; earlier result paragraphs are
historical. The canonical operator handbook remains `deploy/pilot/README.md`.
Security admission requires operator review; no VPS operation is authorized.

Status: **local production-image verification complete; actual VPS rollout/security acceptance not yet approved**. Feature development is frozen. See the [deployment assessment](pilot_deployment_preparation.md), [Docker runbook](../deploy/pilot/README.md) and [matched backup/restore procedure](../deploy/pilot/backup_restore.md). Checkboxes below are actual VPS acceptance gates, not assertions inferred from local tests.

## Before any VPS operation

- [ ] Connection details and explicit authorization supplied; intended Docker context verified.
- [ ] Existing websites, listeners, proxy/certificates, Docker projects/volumes, backups and free capacity inventoried without changes.
- [ ] Review approved immutable revision/image and rollback point; clean build excludes unrelated schema working diff.
- [ ] One unique organization/application project, secret directory, loopback port, database/attachment volumes and hostname per stack.
- [ ] First-organization/additional-organization scope accepted; no automatic provisioning or cross-instance marketplace assumed.

## Image, database and storage

- [ ] On the intended VPS, load the verified Ruby 3.4.13 / Thruster 0.1.30 image by recorded ID/archive checksum; local full regressions are complete.
- [ ] Approved app image builds and precompiles assets; image/dependency security results accepted.
- [ ] PostgreSQL **17** image/digest approved; fresh container init, app role restrictions and cross-project denial tested.
- [ ] All four effective adapters PostgreSQL; complete primary migration chain verified on intended runtime.
- [ ] Empty-only auxiliary bootstrap tested; no db:prepare/db:setup/db:seed or destructive production schema-load shortcut.
- [ ] No demo credentials/UAT data imported; authorized initial organization/identities created securely.
- [ ] Read-only app/worker roots, writable private project attachment volume, secret mount readability and restart persistence tested.
- [ ] DB/worker ports unpublished; web only loopback; actual external firewall/Docker binding probe passes.
- [ ] Existing valid/imported records preserved; ambiguous ownership not inferred or silently remapped.

## Proxy, authentication and confidentiality

- [ ] New vhost diff approved, syntax-tested and gracefully added without replacing existing services/sites.
- [ ] Existing HTTPS/certificates/renewal work; Rails receives trusted fixed Host/scheme; unexpected hosts rejected.
- [ ] Exact application hostname, unique Rails key and host-only Secure/HttpOnly/SameSite cookie verified across subdomains/organizations.
- [ ] Organization creation aliases closed after controlled bootstrap for dedicated instances; invitations/recovery/customer shopping remain supported.
- [ ] Public Inventory access works; private merchant, Property and Patient records/files remain scoped and non-cacheable.
- [ ] Co-manager invitation scope understood: all properties in the active organization; no granular assignment implied.
- [ ] Tenant/patient isolation, revocation and clinical release/version restrictions verified; no privileges inferred across applications.
- [ ] Unsupported anonymous direct-upload metadata endpoint returns 404 in pilot mode; existing multipart uploads and public Inventory images still work.
- [ ] Production error responses reveal no stack traces; query/cookie/referrer access logging avoided; restricted error-log retention reviewed.
- [ ] Real clinical data explicitly authorized only after applicable security/privacy/retention requirements are satisfied.

## Workers, mail and recovery

- [ ] Exactly one intended worker topology; no embedded Puma worker duplication; actual queue work succeeds after restart.
- [ ] Existing SMTP TLS/peer verification, authorized sender and real delivery tested, including recovery and queued mail.
- [ ] Inventory's operator-assisted recovery procedure accepted; no self-service route falsely represented as implemented.
- [ ] IONOS backup product/plan/encryption/retention/operator coverage verified without purchasing/replacing services.
- [ ] Completed matched primary/cache/queue/cable dumps + attachments + release/config metadata covered by backup.
- [ ] Secret/master-key recovery separately protected and available after VPS loss.
- [ ] Restore through provider export/recovery to a new isolated project completed; exact rows/files/history guards, sign-in and writes checked.
- [ ] RPO/RTO measured and accepted; replay of pending email/jobs controlled; data-loss decision required for stale-point recovery.
- [ ] Code rollback and schema-incompatible recovery rehearsed without volume deletion or unrelated service interruption.

## Local preparation evidence

The assessment's verification gate records local SQLite/PostgreSQL tests, production-mode fictional recovery/worker checks, Compose resolution and security scans separately. The actual Docker image, PostgreSQL 17.12 containers, workers, isolated restoration and full updated-runtime regressions are now locally verified in [the final report](pilot_deployment_preparation.md#11-final-production-image-verification--27-december-2026). These do **not** check off actual VPS, security-risk acceptance, HTTPS, SMTP or IONOS restore gates above. No production deployment has occurred.
