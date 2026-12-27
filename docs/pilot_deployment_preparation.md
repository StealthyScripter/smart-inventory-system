# Smart Business Suite — pilot deployment preparation

Status: **configuration and procedure prepared for review; no VPS access or production deployment**. Functional feature baseline: `c47ca34`. Feature development remains frozen. The user's later explicit Docker instruction supersedes the earlier preference to avoid introducing Docker: this preparation uses the repository's existing Dockerfile and independent Compose projects per organization/application. It does not automatically create live instances or move organizations into containers.

## 1. Existing application deployment assessment

| Area | Existing behavior / finding | Prepared configuration |
|---|---|---|
| Runtime | Ruby 3.4.4, Rails 8.1.4.1, Puma 7.2.5, PostgreSQL gem; original Dockerfile builds assets and runs non-root UID 1000. | Reuse the image; exclude development/test gems and workstation vendor/bundle. No runtime dependency added. Web and worker run separately, with read-only image filesystems and per-project uploads. |
| Existing deployment | `config/deploy.yml` is an inventory-era Kamal template with example registry/server/host and its own SSL proxy. It is not configured for the existing IONOS sites or organization-specific project identity. | Do not run Kamal setup/deploy or replace its proxy. [Compose package](../deploy/pilot/README.md) uses only unused loopback ports behind the existing reverse proxy. No new public proxy, orchestration platform, repository split or service purchase. |
| Application selection | `bin/suite` selects APP_PRODUCT and separate development SQLite files; production selection already drives product entry/session context and private route guards. | Keep it unchanged. Each image instance explicitly sets inventory/property/patient. Future domain changes use APP_HOST/cross-app URLs/proxy/TLS configuration, not code. |
| Databases | Production primary accepted DATABASE_URL; cache, queue and cable still defaulted to SQLite. | All four have independent PostgreSQL URLs. Pilot profile requires PostgreSQL and distinct database identities; each project gets its own PostgreSQL container, credentials and volume. SQLite development/test and legacy non-pilot fallbacks remain. |
| Startup/migrations | Original Docker entrypoint could call db:prepare, which can seed fresh installations. | Pilot startup never migrates or seeds. Use an explicit complete primary migration chain and an empty-only auxiliary initializer. No model/schema migration introduced; Rails' production destructive-task guard stays enabled. |
| Jobs | Solid Queue uses the configured queue database; `bin/jobs` is existing worker entry. Puma's embedded worker plugin is optional. | Dedicated worker per project; embedded worker unset to prevent duplicate processing. Logs suppress job arguments to avoid disclosing recovery links or clinical context. |
| Storage | Active Storage Disk or existing optional S3 service; Property files have scoped delivery and public-blob denial. | Private durable Disk volume per project with configurable absolute root. Pilot-only denial of the unused anonymous direct-upload metadata endpoint; authorized multipart uploads retained. Preserve private routes and guards; do not serve storage with proxy filesystem aliases. No new object-storage service. |
| Mail | Example sender/host and no live SMTP configuration. Patient/Property have recovery; Inventory has no self-service recovery route. | APP_HOST and authorized MAIL_FROM/SMTP settings via environment; TLS/peer verification. Existing recovery behavior unchanged. Inventory requires a documented authorized operator recovery procedure. Real SMTP acceptance remains unverified. |
| Sessions/hosts | Product-specific cookie keys already existed; production assumes TLS termination and disables local error details. | Exact APP_HOST allowlist, explicitly host-only Secure/HttpOnly/SameSite cookies and independent secret per project. No parent-domain cookies or shared login database. |
| Health/errors/logs | `/up` reports boot health; production logs stdout with parameter filtering. | Per-container rotated logs, fixed-Host internal health check, proxy access formats omit queries/referrers/cookies, private pages not cached. `/up` does not certify database, SMTP, storage or worker correctness. |
| Backup | Existing archive docs describe logical database and media backups; local UAT had SQLite restore evidence. IONOS product/plan details are not supplied. | [Matched PostgreSQL + attachment recovery procedure](../deploy/pilot/backup_restore.md), supplementing the existing IONOS backup service. No agent install, plan change or provider restore was performed. |

Rails supports environment-driven SMTP/hosts/session configuration; the applicable settings were checked against the [Rails 8.1 configuration guide](https://guides.rubyonrails.org/v8.1/configuring.html). File delivery remains application-authorized; see [Active Storage guidance](https://guides.rubyonrails.org/active_storage_overview.html) and the repository's stronger existing Property guards.

## 2. Property authorization scope

Owner and Manager use the **same existing PropertyMembership operational grant**. Registration creates an organization and its first manager grant. Invitations activate another manager in that organization; every active manager sees all Property records in the selected organization. There is no property creator/individual-assignment authorization field. This meets workspace-wide co-manager access, not a delegated single-property grant.

Verified an invited peer can see both existing properties in the shared workspace, cannot retrieve a foreign organization's property, and loses workspace access after revocation. Inventory/platform/clinical roles grant no Property rights; TenantAccess remains own-tenancy scoped. No unauthorized cross-organization access was found in these checks. **Important boundary:** invite only peers trusted with every property in that workspace. Granular assignments and distinct owner/delegate roles remain deferred, with no new features or permissions introduced.

Dedicated Docker placement is configured by the operator, not inferred from memberships or addresses. Existing multi-organization records are not silently split. Additional organizations require their own project/host/port/secrets. After initial organization bootstrap, the proposed dedicated proxy vhost denies the existing organization-creation signup aliases; Inventory customer shopping/signup and existing invitations/recovery remain available. The application still supports multiple organizations internally. A shared cross-organization marketplace does not exist across independent databases and is not added here.

## 3. Recommended topology and resource estimates

```mermaid
flowchart LR
    Browser --> Proxy[Existing VPS reverse proxy and HTTPS]
    Proxy --> I[Organization A Inventory web: loopback 3100]
    Proxy --> P[Organization A Property web: loopback 3101]
    Proxy --> C[Organization A Patient web: loopback 3102]
    I --> IDB[Private Inventory PostgreSQL + attachment volume]
    IW[Inventory worker] --> IDB
    P --> PDB[Private Property PostgreSQL + attachment volume]
    PW[Property worker] --> PDB
    C --> CDB[Private Patient PostgreSQL + attachment volume]
    CW[Patient worker] --> CDB
```

Each application box/worker/database belongs to its own organization/application Compose project. Repeating the configuration for Organization B creates different networks, volumes, processes and secrets. Each PostgreSQL instance contains primary/cache/queue/cable databases. No database/worker ports are published; web is published only to 127.0.0.1. Compose project naming separates resource namespaces ([Docker project documentation](https://docs.docker.com/compose/how-tos/project-name/)); this is **not** a separate VM/kernel security boundary. Docker/root administrators retain access, and authorization inside the application is still required.

These are **initial planning estimates, not a load-tested VPS specification**:

| Resource | Small pilot planning allowance |
|---|---|
| Web | Approximately 256–768 MiB per app; one process, three threads initially. |
| Worker | Approximately 400 MiB–1 GiB per project including supervisor/dispatcher/worker processes; existing default one worker process with three threads. |
| PostgreSQL | Approximately 256–768 MiB per dedicated container initially; max_connections 60 in this new dedicated container only. Do not alter any existing database server. |
| First organization / all three apps | Nine containers. Allow roughly 6–8 GiB available RAM and 2–4 vCPU as an initial low-load planning range, **plus** headroom for existing VPS sites, builds and backups. Actual admission depends on measurements; memory caps are not capacity certification. |
| Disk | Plan roughly 30–50 GiB free initially for images, retained releases, database growth, uploads and temporary matched backup/restore sets; size retention from measured data/upload rates. Do not count offsite quota as local free space. |
| Additional organizations | Repeat per-project resource costs; dedicated containers are intentionally more expensive than shared row-level tenancy. Do not admit unbounded projects. |

VPS specs and existing load were explicitly deferred by the user. No capacity claim or purchase recommendation is made. The local workspace has about 2 GiB free/99% used, so a full Rails application image build/start rehearsal was **not** attempted. A cached PostgreSQL 17.12 image was subsequently found and used for two isolated local database-container rehearsals without pulling images. No existing images, containers, volumes or files were pruned. Docker CLI/Compose configuration validation was performed locally only. Verify Docker Engine/firewall behavior before pilot exposure; [Docker documents loopback publication and older-version caveats](https://docs.docker.com/engine/network/port-publishing/).

## 4. Environment and PostgreSQL plan

Use [instance.env.example](../deploy/pilot/instance.env.example) separately for inventory/property/patient. Set ORGANIZATION_KEY, APP_PRODUCT, APP_INSTANCE (derived), APP_HOST, unused APP_PORT, immutable APP_IMAGE, database role, existing SMTP sender/domain/TLS and cross-app URLs. Mount independent external secret files for database administrator/application passwords, Rails secret, optional master key and SMTP password. Secrets are never embedded in the template or image. File-backed Compose secrets require protected host directories, readable container mounts and encrypted recovery; they are not an encrypted vault.

The official PostgreSQL 17 image initializes a **new** dedicated volume with a non-superuser/non-createdb application role and four owned databases, revoking PUBLIC database access. Only the DB container receives its administrator password. Startup derives application URLs from the file-mounted password; app/worker do not receive an administrative credential. Database passwords may be rotated with an explicit role/config restart procedure; changing secret files alone does not change an existing PostgreSQL role. The init script never re-runs on a populated volume. No public 5432 mapping exists. The cached local PostgreSQL 17.12 image successfully ran the init script, restricted app role, complete migration chain and auxiliary setup; cross-project credentials and container-network access were denied. A second isolated 17.12 project restored all four Property databases from the local PostgreSQL 15.20 logical backup and retrieved private PDF/history/balances. This verifies the database image path, not the unbuilt Rails image or the VPS.

Do not put a shared production database behind independent organization containers and call that physical isolation. Do not share APP_SECRET/volume paths between stacks. The source still contains all domain tables per instance; APP_PRODUCT and authorization govern routes. No schema splitting or new tenancy model is introduced.

## 5. Reverse proxy and deployment/rollback procedure

The detailed [deployment runbook](../deploy/pilot/README.md) covers clean-source image preparation, external configuration/secrets, PostgreSQL bootstrap, explicit migrations, web/worker start, one-organization bootstrap and validation before proxy admission. Its [Nginx](../deploy/pilot/proxy/nginx.conf.example) and [Apache](../deploy/pilot/proxy/apache.conf.example) templates are alternatives to merge into **new** vhosts on the existing server. Certificate paths, ACME renewal, ports, log names and allowed hosts require actual infrastructure review. Existing sites, global configuration, certificates and listeners are not overwritten.

The public proxy must enforce HTTPS and trusted forwarded headers; Rails intentionally assumes SSL termination there. No attachment-volume Alias, shared-page cache, public internal ports, broad cookie domain or extra TLS proxy is introduced. Access logs omit query strings, cookies and referrers; error logs can still contain request context and require restricted access/retention review before clinical use. Syntax-test and review the exact proposed server diff before any future reload. The proposed 110 MiB request cap accommodates existing Property upload batches; larger Inventory batches require smaller existing edits. Upload/memory/time limits need capacity review. Actual domain/HTTPS/proxy validation remains blocked until authorization and details are supplied.

Rollback uses a recorded compatible previous image without changing data volumes, or a matched database/attachment/configuration restore into a new isolated project when schema/data recovery is required. No automatic db:rollback, destructive migration, volume deletion, global prune or unrelated service replacement. Restoring an older point can lose later records and requires an explicit recovery decision. A future domain migration changes environment/proxy/DNS/certificate configuration only and requires reauthentication/reissued old absolute links.

## 6. Backup and recovery

[The backup runbook](../deploy/pilot/backup_restore.md) stops only the selected project's web/worker writers, dumps all four databases, archives its matching attachments, records image/configuration and verifies checksums. Secrets are recovered separately under the existing encrypted policy. A plain copy of live PostgreSQL files or an untested VM snapshot is not claimed as a consistent application backup. PostgreSQL custom-format dumps and restore behavior were checked against [pg_dump](https://www.postgresql.org/docs/17/app-pgdump.html) and [pg_restore](https://www.postgresql.org/docs/17/app-pgrestore.html) documentation.

The existing IONOS plan should cover completed matched bundles and separately protected configuration/keys, using its current agent/storage/retention arrangement where supported. [IONOS describes selecting recovery points and recovery/download options](https://www.ionos.com/help/server-cloud-infrastructure/cloud-backup/restoring-backups/). Its actual product, coverage, encryption, retention, recovery access and an exported restore must be verified with the authorized operator. No provider console was accessed or configured, and no provider recovery guarantee is claimed.

## 7. Pre-existing schema difference

`db/schema.rb` was dirty before this work: **155 added / 156 removed lines**, header version still `2026_12_26_210000`. It reorders existing merchant contact/sale/expense/procurement declarations, foreign-key/index declarations and history-installer ordering, with formatting changes. SHA-256 of the original working bytes: `36b4c2b87ecc80740ac0b373538f6e7489f58c7349ef5d220744c28d6a2b5f79`.

Committed and working schemas were separately loaded into disposable in-memory SQLite databases. Sorted column/type/default/null metadata, indexes, foreign keys, check constraints and trigger definitions matched: **83 tables and 40 history triggers**. This is a structural SQLite comparison, not a claim about the intent of unrelated work or a substitute for migration chains. The original bytes remain untouched and are excluded from this preparation. Image builds must use reviewed **committed clean source**, never accidentally absorb this workspace diff. No schema migration was added.

## 8. Verification and production security findings

Final local results are recorded in the verification gate below. The production [readiness checklist](production_readiness_checklist.md) distinguishes completed local checks from actual infrastructure acceptance. Important existing limitations remain:

- **Runtime security blocker:** the development/default runtime is Ruby 3.4.4. The [upstream November 2026 advisory](https://www.ruby-lang.org/en/news/2026/11/18/multiple-vulnerabilities-in-regexp-and-string/) includes Ruby 3.4.0–3.4.12 in its affected versions. Pilot Compose now requires an explicit security-reviewed build argument, proposing **3.4.13**; no major-version upgrade is proposed. The current local suite was run on 3.4.4, so the patched image must be built/scanned and fully regression-tested before promotion. Development `.ruby-version` and business dependencies remain unchanged. A clean gem advisory scan does not clear interpreter/OS vulnerabilities.
- Inventory has no self-service password recovery route; use an authorized, identity-verified operator procedure through existing account mechanisms, with audit/notification and credential-bound session revocation. Do not add a recovery feature under this freeze.
- No production demo cleanup was performed because no production database was accessed. Use clean new databases, never run/import fictional seed/UAT datasets, and bootstrap only authorized pilot identities with independently generated credentials. Existing production/imported records require preservation review, never deletion as cleanup.
- Clinical data remains prohibited until applicable confidentiality/privacy, access, retention, recovery and operational requirements are accepted. This is not a medical-device/privacy certification or penetration test.
- Confirmed security finding: an anonymous, CSRF-valid request to the default Active Storage direct-upload metadata endpoint returned 200. The pilot-only guard now returns 404 before any database access; existing multipart photos and private downloads/public Inventory images remain supported. No new upload or authorization engine was introduced. Proxy examples also deny that unused endpoint.
- Existing default Brakeman ignore and the unchanged all-checks Stripe environment-variable-name findings remain documented; payment collection is not enabled. No new suppression or dependency change is introduced.
- Raw image display is supported; the existing optional image-processing dependency/variant functionality is not added under this deployment preparation. Full image/container scanning and actual asset/runtime startup remain release gates.

## 9. Outstanding decisions and blockers (separate from feature work)

| Priority | Review item | Current boundary |
|---|---|---|
| Critical security gate | Build and test Ruby 3.4.13 (or a subsequently reviewed patched 3.4 version); do not deploy the legacy 3.4.4 default. | Proposed via PILOT_RUBY_VERSION; patched application runtime not yet tested. |
| Critical start gate | VPS connection authorization; exact Docker context, engine, capacity and coexistence with existing services. | Not supplied; user deferred details. No VPS access or installation. |
| Critical start gate | Build/scan the patched Ruby application image and run all nine containers, confirming secret mounts, read-only filesystems, persistence and loopback exposure. | Compose and PostgreSQL 17.12 database containers/roles/isolation verified; full Rails image/startup remains unverified under local disk constraints. |
| Critical start gate | Exact temporary domain, new vhost/HTTPS/certificate renewal, default-host handling, firewall and external probe. | Templates only; existing websites/configuration untouched. |
| Critical start gate | Real SMTP sender/TLS/delivery, password recovery and queued-mail delivery. | Local worker mail captured in a test adapter; no external mail sent. |
| Critical start gate | Existing IONOS plan includes matched bundles + secret/config recovery; restore/export witnessed and RPO/RTO accepted. | Local PostgreSQL + attachment restore verified separately; provider restore unverified. |
| Critical for clinical use | Security/privacy/retention/access approval and real-data policy. | Fictional data only. |
| Important decision | Additional organization host/port allocation, dedicated-instance signup closure and marketplace expectations. | No automatic organization provisioning, data splitting or federated marketplace. Invitations remain organization-wide. |
| Important operations | Inventory operator recovery procedure, credential rotation, backup cadence/retention, log access/retention and monitoring ownership. | Existing mechanisms only; no new application features/services. |

Feature development remains frozen. Present and review this package first; do not execute the VPS procedure or admit real users/data merely because local tests pass.


## 10. Local verification gate — 27 December 2026

| Check | Actual result |
|---|---|
| Full application regressions | **558 SQLite / 564 PostgreSQL examples, zero failures**, on the existing Ruby 3.4.4 test runtime. Eight new deployment/Property-scope cases were added to the 550/556 functional baseline. These are not results for the proposed Ruby 3.4.13 image. |
| Static checks | 479 Ruby files lint clean; eager loading, Bash syntax and diff checks pass. Default Brakeman: zero warnings/errors, unchanged existing ignore. All-checks retains only the two existing Stripe environment-variable-name findings. |
| Gem/importmap audit | Temporary bundler-audit 0.9.3 against fresh ruby-advisory-db `24f2693b60b0c1cba775be26557558bb0d1bd9b3`: no vulnerable locked gems. Importmap: no vulnerable packages. No Gemfile/lockfile or runtime dependency change. Interpreter/OS/container scanning remains a separate gate. |
| Compose/configuration | Six configurations (two fictional organizations × three apps) resolved with distinct project networks/volumes, private DB/worker services and loopback web publication. Secret values remain external. Missing/duplicate database settings and malformed URLs fail closed without credential disclosure; auxiliary initializer refuses existing schemas. |
| PostgreSQL + files recovery | Three application fixtures on local PostgreSQL 15.20: all twelve primary/cache/queue/cable dumps restored to new databases with exact rows, sequences, constraints, trigger definitions/function bodies and three attachment archives. Total 306 tables checked. Separate production-mode Rails processes authenticated users, retrieved balances/files/correction history, rejected foreign hosts/cookies and exercised cache/queue workers; mail captured by a test adapter. |
| Actual Docker PostgreSQL 17 | Two uniquely named local projects using cached **17.12**: non-superuser/non-createdb app role, four databases, distinct private networks/volumes and no published DB ports. Complete fresh migration chain and auxiliary bootstrap passed as the restricted role. Another project restored the four Property dumps from PostgreSQL 15, preserving private PDF, 375 balance and SQL history protection. Cross-project password and container-network access denied. Rails app image remains unbuilt. |
| Confirmed upload security correction | Anonymous CSRF-valid direct-upload metadata request reproduced HTTP 200 before the pilot guard, then HTTP 404 before DB access. Production tests retain valid authenticated multipart photos/private downloads and public Inventory image delivery. Production job arguments/blob metadata and proxy query/referrer/cookie access logging are suppressed. |
| Property scope | Invited co-manager sees all properties in the selected organization, foreign organization denied, revocation enforced; no creator-only/granular property policy invented. |
| Preservation | Pre-existing schema working bytes unchanged, structurally compared in isolated SQLite and excluded. No seed execution, original dataset reset, real clinical data, new feature, VPS access or production deployment. |

Ignored local scripts/logs/backups are under `tmp/pilot-preparation`; no credentials, cookie values, databases, exports or Docker volumes enter the patch. Native production-mode requests are not a browser/TLS certification. Temporary database projects are rehearsal-only; existing Docker resources and VPS services are untouched. See the readiness checklist for all remaining operator approvals and infrastructure gates.
