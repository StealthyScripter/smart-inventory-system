**Current security-follow-up notice — 31 December 2026:** the supported-image
verification, exact source/image manifest and unresolved findings are recorded in
`tmp/v1-security-followup/package/`. The previous packages remain preserved at
`tmp/v1-security-release/package/` and `tmp/v1-pilot-release/package/`.
Application functionality, authorization and schema remain frozen. The operator
selected vendor-supported builds and retained vendor-unpatched blockers; public
deployment is still blocked, not risk-approved. The dated image/runtime handoffs
below are historical and do not override the current manifest or
[single operator handbook](../deploy/pilot/README.md).

**Current source notice — 28 December 2026:** Property/Patient presentation refinement is ready for manual review. The image references below certify the earlier runtime only; they do not contain the new UI/EAT handling. Rebuild, retest and rescan before a refined Property/Patient deployment. Inventory and deployment architecture are unchanged. See [the current interface register](acceptance_review_register.md).

Current v1.0 feature baseline: `bcfad035bd94fbbd5db10ed2e026bc688edf9868`.
The current image/source manifest, verification report and residual findings are
generated under `tmp/v1-security-followup/package/`; earlier result paragraphs are
historical. The canonical operator handbook remains `deploy/pilot/README.md`.
Security admission requires operator review; no VPS operation is authorized.

> Current interface/hostname work changes application source. Historical image results below certify only their recorded revisions; `smart-suite:79ae084-ruby3.4.13` does not contain this work. A new image has not been built or production-verified. See the [current interface register](final_interface_register.md) and existing deployment runbook. Local verification is not VPS/DNS/HTTPS/SMTP/offsite-recovery verification.

**Current release:** section 14 supersedes earlier image, timezone and readiness references. Earlier sections retain historical evidence. No VPS deployment has been performed.

# Smart Business Suite — pilot deployment preparation

**Current handoff:** the final interface/runtime image is `smart-suite:14eb55f-ruby3.4.13`. See section 13 for the final security/timezone review, section 12 for image provenance, and [the consolidated acceptance register](acceptance_review_register.md) for current evidence and explicit remaining gates; earlier revision/image results below are historical.

Status: **actual production image and local three-application rehearsals verified; no VPS access or production deployment**. [Section 12](#12-final-interface-acceptance-and-rebuilt-image--27-december-2026) is the current PASS/FAIL/NOT VERIFIED report and supersedes the earlier local-build/runtime limitations below. Sections 1–10 retain preparation history. Functional feature baseline: `c47ca34`. Feature development remains frozen. The user's later explicit Docker instruction supersedes the earlier preference to avoid introducing Docker: this preparation uses the repository's existing Dockerfile and independent Compose projects per organization/application. It does not automatically create live instances or move organizations into containers.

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

VPS specs and existing load were explicitly deferred by the user. No capacity claim or purchase recommendation is made. At the preparation gate the local workspace had about 2 GiB free/99% used, so the Rails image rehearsal was deferred. The final gate below began with 1.6 GiB free; explicitly authorized unused-build-cache cleanup made the actual image build/rehearsal possible. A cached PostgreSQL 17.12 image was subsequently found and used for two isolated local database-container rehearsals without pulling images. No existing images, containers, volumes or files were pruned. Docker CLI/Compose configuration validation was performed locally only. Verify Docker Engine/firewall behavior before pilot exposure; [Docker documents loopback publication and older-version caveats](https://docs.docker.com/engine/network/port-publishing/).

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

- **Historical runtime blocker, resolved at the final gate below:** the prior development/default runtime was Ruby 3.4.4. The [upstream November 2026 advisory](https://www.ruby-lang.org/en/news/2026/11/18/multiple-vulnerabilities-in-regexp-and-string/) includes Ruby 3.4.0–3.4.12 in its affected versions. Pilot Compose now requires an explicit security-reviewed build argument, proposing **3.4.13**; no major-version upgrade is proposed. The current local suite was run on 3.4.4, so the patched image must be built/scanned and fully regression-tested before promotion. Development `.ruby-version` and business dependencies remain unchanged. A clean gem advisory scan does not clear interpreter/OS vulnerabilities.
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


## 10. Historical preparation gate — 27 December 2026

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

## 11. Final production image verification — 27 December 2026

**Local functional readiness: PASS. Production security acceptance: NOT VERIFIED. Actual IONOS deployment: NOT VERIFIED and not performed.** This report does not equate a completed vulnerability scan with a clean scan. The image is a verified local deployment artifact with explicit residual findings; production admission still needs the security/infrastructure decisions below. Feature development remained frozen. No interface, authorization, business service, schema migration or architectural redesign was added.

### Release identity and authorized fixes

With explicit user approval, `main` was fast-forwarded from `c47ca3436aa88a58941fe43b21f9f53ccece50e1` to the already-approved `pilot/docker-preparation` revision `9efc40e`. Two deployment fixes were then committed/pushed on `main`: `8062bab` updates Ruby's default patch and the vulnerable bundled Thruster binary; `b788ac3` fixes the reproduced Solid Queue startup failure. The original working checkout stayed on its branch with only the original schema difference; verification used a separate clean worktree.

| Identifier | Verified value |
| --- | --- |
| Runtime source commit | **`b788ac3681e07693f68626c543f43fa6df510d8b`**, clean committed `main` at build time. The subsequent report/template commit contains no application-runtime change. |
| Image tag / platform | **`smart-suite:b788ac3-ruby3.4.13`**, **linux/amd64** |
| Local Docker image/config digest | **`sha256:6905655dad18f3f1ea930a8a2b3cc6f8184e5df92e4615691ac5e3be656921aa`**; source label matches the full runtime commit. This is not a registry RepoDigest; no registry publication or pullable app manifest was created. |
| Runtime | **Ruby 3.4.13**, Rails 8.1.4.1, Thruster **0.1.30**; actual UID/GID 1000. [Ruby's release](https://www.ruby-lang.org/en/news/2026/11/18/ruby-3-4-13-released/) includes security fixes, and [3.4 remains maintained](https://www.ruby-lang.org/en/downloads/branches/). No major Ruby upgrade. |
| Resolved Ruby base | `ruby:3.4.13-slim`, index **`sha256:99bc83f8c9df265e93b92afda71c3a01af9e826b51208383c48619c1e57ef109`**; Debian 13.8. |
| PostgreSQL | **17.12**, `postgres:17-bookworm@sha256:b05ed042e6779f57c6a9b67eb475035c254a7ac8b6dfb1280491aa5bd83da3b8`; Debian 12.15. No existing database major/version was changed. |
| Deployable image archive | `smart-suite-b788ac3-ruby3.4.13-amd64.tar.gz`, **211,153,052 bytes**; SHA-256 **`9ec113cf46efe9b0c3a85ec3a44188b9b78ef8292f7adeed19130d7d3c92a0bb`**. Reloaded locally and matched the exact tested image ID. |
| Evidence location | Ignored `tmp/production-image-verification` in the original checkout: build metadata/logs, scanner JSON/database metadata, fixtures and per-project checks, snapshots/dumps, archive/checksum. No generated data, secrets, logs or exports are committed. |

The worker defect was demonstrated both by actual repeated container exits and a failing focused regression: three configured job threads require at least five database connections including Solid Queue overhead. The fix overrides only worker `RAILS_MAX_THREADS` to 5; web remains 3. The regression failed before the fix and passed afterwards. The security update changed only `.ruby-version`, Docker's matching default and the three locked Thruster platform versions. No broad dependency update or scanner ignore was added.

### PASS / FAIL / NOT VERIFIED matrix

| Check | Status | Actual evidence / limit |
| --- | --- | --- |
| Latest approved main / preservation | **PASS** | Approved branch merged/pushed, fixes pushed, clean committed runtime built. Original `db/schema.rb` SHA-256 remains `36b4c2b87ecc80740ac0b373538f6e7489f58c7349ef5d220744c28d6a2b5f79`; it was never staged or built. |
| Disk and Docker preservation | **PASS** | Checked before build: 1.6 GiB free. Explicitly approved **unused build cache only** cleanup reported 14.75 GB logical cache and increased physical free space to about 8 GiB. Every pre-existing image/container/volume/network ID was verified retained. No existing database, image, container or volume was removed. |
| Production build / native dependencies | **PASS** | Existing multi-stage Dockerfile built successfully with assets and Bootsnap. Bundled `pg`, SQLite, YAML, OpenSSL and Nokogiri loaded; actual libpq 19 client connected to PG 17.12, SQLite gem library 3.55.0, libyaml 0.2.5, OpenSSL 3.5.10. Dependencies were rebuilt, not copied from workstation vendor storage. |
| Actual application startup / assets | **PASS** | Inventory, Property and Patient each ran production-mode web + worker + dedicated PG Compose projects. All nine original service containers started; `/up`, real loopback HTTP CSRF sign-in, Secure/HttpOnly/SameSite host-only cookies, dashboards and compiled stylesheet delivery passed. |
| Fresh initialization and migrations | **PASS** | All three empty database volumes initialized restricted app roles and distinct primary/cache/queue/cable databases; empty-only auxiliary initialization and the complete explicit primary migration chain passed as the non-superuser app role. Fixture setup first asserted zero users/accounts. No db:prepare/setup/seed or production destructive-task bypass. |
| Authentication / authorization | **PASS** | Actual-image integration requests and real HTTP logins. Foreign account Product/Property/Patient records denied; Tenant denied manager workspace; clinic Administrator denied clinical notes and had operational Reports only; Patient saw only exact-identity verified/released current data. Unexpected Host and foreign/renamed cookies denied. Denied history overwrites did not persist. |
| Existing Inventory workflows | **PASS** | Receipt through StockPosting, paired transfer, grouped POS sale with exact retry, pending checkout with no stock deduction, confirmation deduction, public product/image retrieval and real timed stock-hold expiry. Full regressions cover procurement/expenses/contact and other Inventory paths as well. No payment collection was enabled. |
| Existing Property workflows | **PASS** | Explicit manager/tenant grants, lease and authenticated PDF, cumulative partial receipt and exact retry, 375 remaining balance, tenant own released lease, foreign lookup denial, immutable condition and restored SQL history guard. |
| Existing Patient workflows | **PASS** | Partial flowsheet and retry, append-only observation correction, verification/release, provider chart, operational Administrator report, exact patient portal identity and restored SQL history guard. A standalone synthetic storage blob tested instance storage; no new patient file feature was invented. |
| Separate workers | **PASS** | Each actual Compose worker completed an existing queued job. Inventory's worker also released a real timed reservation without changing on-hand. Worker tests passed on restored projects. No embedded Puma worker enabled. This is not a real SMTP delivery test. |
| Persistent files / DB and container restarts | **PASS** | All three database, web and worker containers restarted; fresh authentication and domain/file/history retrieval passed. Exact primary-table and attachment hashes matched the stopped pre-backup state. Expected queue process/heartbeat changes are not represented as immutable business history. |
| Matched backup / isolated restoration | **PASS** | Twelve PG databases (four per application) and three matching attachment payloads restored to new projects. **306 tables**, sequences, function bodies, **37 primary history triggers per application**, complete row hashes and attachment hashes matched before restored workers started. Restored auth/domain/worker checks passed. Rehearsal elapsed times: Inventory 159.2s (includes deliberate test-orchestration pause), Property 93.2s, Patient 90.4s; these are fictional-data local timings, not IONOS RTO guarantees. |
| Organization/application isolation | **PASS** | Six projects had disjoint DB networks and volume sets, independent secrets and no DB/worker published ports; web binding loopback only. Cross-project password/cookie rejection passed for each product. Even correct destination credentials could not cross the Docker network boundary. Renamed Inventory cookie was rejected by Patient. App roots were read-only, non-root and cap-dropped. |
| Updated-runtime full regressions | **PASS** | **565 SQLite / 571 PostgreSQL examples, zero failures**, inside a matching-source Ruby 3.4.13 test image derived from the build stage. Test-only gems/compiler never entered the production image. SQLite used its isolated default storage/test.sqlite3; PG used a new dedicated test database. Includes all applications and adapter concurrency cases. Zeitwerk passed on both adapters. |
| Static/dependency checks | **PASS** | **481 Ruby files**, no lint offenses; default Brakeman no warnings with the existing ignore; importmap audit no vulnerable packages. No new ignore/suppression. |
| Production image vulnerability scan | **PASS** | Actual application image and exact PG image scanned by checksum-verified **Trivy 0.77.0**; vulnerability DB updated **2026-12-27T13:24:06Z**. OS and Ruby/Go/JS packages included; Java archives excluded because this is not a Java runtime. All findings retained in JSON; no severity or unfixed filter applied. Scan execution does not mean no findings. |
| Vulnerability-free image | **FAIL** | Remaining upstream OS/default-gem and PG-image findings are detailed below. It would be incorrect to advertise zero critical/high findings. |
| Final production security acceptance | **NOT VERIFIED** | No blanket risk waiver or penetration/security certification. Vendor/context triage below distinguishes findings from active exposure, but outstanding upstream findings still need the operator's release-security policy/review. |
| VPS CPU/RAM/disk/coexistence | **NOT VERIFIED** | No VPS connection or inventory supplied. Only local x86_64 Docker Engine 29.10.0 / Compose 5.8.0 tested; other architecture requires separate build/verification. |
| Actual domains, reverse proxy, external HTTPS/firewall | **NOT VERIFIED** | No DNS, proxy config, certificate, firewall or existing site changed. Internal HTTP tested through production Host/scheme assumptions; no external HTTPS/certificate-renewal certification. |
| Real SMTP / recovery delivery | **NOT VERIFIED** | Fictional loopback SMTP configuration only; no external mail sent. Existing production sender/relay/TLS/worker delivery still need infrastructure verification. |
| IONOS backup plan / offsite recovery / RPO-RTO | **NOT VERIFIED** | Local matched dumps/attachments restored; actual provider encryption, retention, plan coverage/export and VPS disaster recovery were not accessed. |
| Production rollout | **NOT VERIFIED** | Explicitly not deployed. No real customer/patient data used and no VPS action taken. |

### Security findings and triage

Initial scanning found **51 High + 1 Critical** findings in Thruster 0.1.16's bundled Go binary, including CVE-2025-68121, with available fixes. Updating only Thruster to **0.1.30** removed all its reported findings in the final scan. Ruby 3.4.4 was replaced by the officially maintained 3.4.13 patch, addressing [the upstream interpreter advisory](https://www.ruby-lang.org/en/news/2026/11/18/multiple-vulnerabilities-in-regexp-and-string/). Interpreter version/advisory verification supplements the scanner; a RubyGems-only audit would not establish interpreter security.

Remaining **package findings, not unique CVE counts**:

| Scan target | Critical | High | Medium | Low | Unknown |
| --- | ---: | ---: | ---: | ---: | ---: |
| App Debian OS packages | 1 | 126 | 303 | 410 | 120 |
| App Ruby packages/default gems | 0 | 0 | 1 | 1 | 3 |
| Final Thruster / JS packages | 0 | 0 | 0 | 0 | 0 |
| PG Debian OS packages | 3 | 102 | 282 | 202 | 33 |
| PG gosu binary | 1 | 29 | 32 | 4 | 0 |

Neither OS scan supplied a fixed distribution package version for its reported findings. No unstable Debian repository, custom native-library fork or blanket ignore was introduced to manufacture a clean result. Notable critical/default-gem entries:

- **libxml2 CVE-2026-6653** appears in both OS images. [Debian labels it a minor issue/no-DSA or postponed in these stable releases](https://security-tracker.debian.org/tracker/CVE-2026-6653), despite scanner Critical. Rails' actual Nokogiri uses its separately packaged **libxml2 2.13.9**, not that system 2.9-based library. System libvips image analysis is not enabled by the existing MVP; raw Inventory images and private Property PDFs were tested. This explains exposure limits; it does not remove the installed OS finding or clear every other High entry.
- **PG libsqlite3 CVE-2025-7458**: [Debian calls the bookworm issue minor/no-DSA](https://security-tracker.debian.org/tracker/CVE-2025-7458). The service is PostgreSQL and does not execute user-supplied SQLite SQL; app production configuration explicitly requires PostgreSQL for all four DBs. No SQLite database was used in production instances.
- **PG zlib CVE-2023-45853**: [Debian says the affected contrib/minizip code was not built into the bookworm binary packages](https://security-tracker.debian.org/tracker/CVE-2023-45853). Retained in the raw scan, not silently suppressed.
- **PG gosu CVE-2025-68121 / Go findings**: gosu is the official-image identity-switch/exec helper, not a TLS/HTTP listener. [Upstream documents that it execs the target and leaves the process lifecycle](https://github.com/tianon/gosu). No public PostgreSQL port or gosu network service was exposed. Its embedded Go version still produces scanner findings; a source-level reachability/security certification was not performed.
- **Ruby JSON 2.9.1 / CVE-2026-54696** is an installed default-gem finding. Bundler actually loads locked **JSON 3.3.2**, verified inside the image. **RDoc 6.14.0 / GHSA-r7hm-9qmr-qfh4** concerns the Windows ri documentation server; this Linux image runs neither ri nor a documentation server. **Psych 5.2.2** has three scanner Unknown advisories (GHSA-cc8r-2g8f-7gh9, GHSA-g66p-mmhj-j648, GHSA-jq8v-72r3-49jr); application source has no untrusted YAML input endpoint, and YAML use remains trusted configuration. These are retained follow-up items, not a claim that the installed default gems disappeared.

The specific vendor/context-limited items above can be reviewed as nonblocking pilot exceptions under the operator's policy. The rest of the High/Unknown OS entries have **not** been individually demonstrated harmless. If policy requires zero such findings or individually approved exceptions, **security admission remains blocked** until that review/remediation is completed. No deployment approval or blanket acceptance is implied by this report. A successful scan and passing functional tests do not override this boundary.

### Deployment instructions, capacity and stop point

The existing [Docker runbook](../deploy/pilot/README.md#verified-production-image-and-exact-buildtransfer-commands) now gives exact clean-build, checksummed archive/load, external environment/secrets, explicit migration/startup, update and compatible rollback commands. The existing [backup/restore procedure](../deploy/pilot/backup_restore.md) remains the single matched recovery guide, now with fail-fast/new-directory guards. The environment template pins the tested image/Ruby/PostgreSQL references, while still requiring the real organization, domains, SMTP and external secret paths. No parallel deployment guide or automatic provisioning was created.

Measured local idle/startup memory was approximately **150–190 MiB per web**, **200–290 MiB per worker**, **55–95 MiB per PG**, roughly **1.3–1.7 GiB** across the nine primary service containers with fictional low-load data. This is not a load/capacity test. Continue planning **6–8 GiB available RAM and 2–4 vCPU for the three applications**, plus headroom for the VPS's existing sites/proxy/OS/uploads and backups; the configured maximum caps total about 7.5 GiB. Plan **30–50 GiB free disk** initially, with growth/retention sized from actual data. Building on a constrained VPS is unnecessary when transferring the verified archive. The actual IONOS machine must still be inventoried before assigning ports or admitting traffic.

**Confirmed deployment-code blockers fixed:** vulnerable default interpreter/bundled Thruster; worker pool too small to start. **Genuine remaining admission gates:** residual vulnerability review under the operator's security policy; actual VPS capacity/architecture/coexistence, authorized hostname/proxy/TLS/firewall, real SMTP and IONOS recovery coverage. **Nonblocking functional follow-ups:** existing unsupported image variants emit warnings but raw uploads/downloads work; Bundler's non-writable-home notice uses private tmp storage; broad load/accessibility/other-architecture testing and existing feature backlog remain outside this frozen pilot task.

The archive and runbooks are ready for the subsequent authorized infrastructure step, subject to those admission gates. No VPS deployment, data splitting, provider purchase, unrelated Docker cleanup or feature development was performed. Task-created rehearsal services were stopped after evidence collection; their containers/volumes and all pre-existing resources are retained. Do not deploy the fictional data or treat the local timings as provider recovery guarantees.

## 12. Final interface acceptance and rebuilt image — 27 December 2026

The final runtime-changing `main` revision is **`14eb55f22d5aafdfc3ef088d9c0313246fdf9b2d`**. Corrections are limited to the authorized compact Patient spreadsheet, distinct timestamp pagination (a reproduced history-access blocker), and demonstrated responsive spacing/table defects. No models/services, business transitions, grants, migrations, dependencies or deployment architecture changed. The consolidated [acceptance register](acceptance_review_register.md) contains exact page/role coverage, named workflows, resolved/outstanding findings, local preview/gallery instructions and explicit limitations.

| Current check | Result |
|---|---|
| Identified page rendering | **PASS: 224/224 pages; 959/959 authorized desktop page-role cases**; 672 distinct layout/viewport captures |
| Complete exhaustive browser interactions | **NOT VERIFIED**: named workflows passed, but every action/CRUD permutation for every page/role was not executed |
| Full SQLite/PostgreSQL regressions, exact final revision | **PASS: 569 / 575 examples, zero failures**, Ruby 3.4.13 |
| Static/loading checks | **PASS:** 482 Ruby files with no lint offenses, Zeitwerk, configured Brakeman, importmap audit |
| Rebuilt production image | **PASS:** existing production Dockerfile; assets/runtime/startup, dedicated PostgreSQL projects, separate workers |
| Actual-image real-browser verification | **PASS:** 51 desktop/tablet/mobile smoke cases including all three Patient views; local HTTPS proxy only |
| Recovery, persistence, isolation | **PASS:** all three applications; matched four-database/attachment restores and restart checks; foreign cookie/password/network access denied |
| Vulnerability scan execution | **PASS:** final image scanned with Trivy 0.77.0; existing PostgreSQL digest scan retained |
| Vulnerability-free image | **FAIL:** upstream OS/default-gem findings remain; existing context triage in section 11 still applies |
| Final security admission / actual VPS readiness | **NOT VERIFIED:** no security waiver, VPS access, external DNS/proxy/TLS/SMTP or offsite recovery certification |

Final image: **`smart-suite:14eb55f-ruby3.4.13`**, linux/amd64, local image/config digest **`sha256:9e88c1b5b6470d5b3276945b41ee10ece95125efdf87ca92f8c19427e7b127ff`**. This is not a registry manifest digest. Archive `tmp/acceptance-review/smart-suite-14eb55f-ruby3.4.13-amd64.tar.gz` is **194,198,704 bytes**, SHA256 **`7044eb6a9fcd951254b8a6aebb8027455865042badfd64f741943504dbb4cb18`**, with a portable sibling `.sha256`. Use the updated existing [build/transfer/start/update/rollback runbook](../deploy/pilot/README.md) and unchanged [matched backup/restore procedure](../deploy/pilot/backup_restore.md). Do not deploy the older image or transfer fictional databases/secrets.

The actual final application scan retains **1 critical, 126 high, 303 medium, 410 low and 120 unknown OS findings**, plus installed default-gem metadata (one low, one medium, three unknown). `libxml2` CVE-2026-6653 has no fixed Debian package reported. Ruby 3.4.13 remains the latest 3.4 patch on the official [release list](https://www.ruby-lang.org/en/downloads/releases/) and 3.4 is in [normal maintenance](https://www.ruby-lang.org/en/downloads/branches/), checked for this review. No upgrade to a new Ruby major or broad dependency refactor was introduced. Residual security admission remains a genuine gate before real pilot data.

The gallery/evidence directory is `tmp/acceptance-review/evidence/index.html`. Generated screenshots, data and private orchestration are excluded from Git. The three fictional SQLite previews remain available on loopback 3370–3372; production rehearsal services were stopped with all images/containers/networks/volumes/databases retained. Docker's local automatic address pool exhaustion was handled through ignored recovery-only overrides using unused explicit subnets; no production Compose network configuration changed. Current operator capacity planning remains **6–8 GiB available RAM / 2–4 vCPU / 30–50 GiB free disk plus existing-service, upload and backup headroom**; actual IONOS sizing is not verified.

No VPS deployment, DNS/TLS change, external message, unrelated cleanup or new feature was performed. The original unrelated schema diff remains unchanged. Further application work remains frozen pending the user's qualified acceptance review.

## 13. Accepted staging interface — final release security review

The user accepted the interfaces and simplified MVP for staging. Exhaustive UI review is no longer a release requirement; the evidence and earlier limitations remain historical. This release pass changes documentation and a focused timestamp regression only: **no application/runtime/image/configuration change, dependency update, new timezone system or screenshot regeneration**. The verified runtime image and archive in section 12 remain exact; later documentation/test commits do not change their runtime provenance.

### Supported updates and remaining security decisions

On 27 December 2026, both exact retained images were checked against their configured official Debian repositories using `apt-get update` followed by **simulation only** (`apt-get -s upgrade`): **zero upgrades, zero held packages**. The current official `postgres:17-bookworm` manifest is still the pinned `sha256:b05ed042e6779f57c6a9b67eb475035c254a7ac8b6dfb1280491aa5bd83da3b8`. [PostgreSQL upstream](https://www.postgresql.org/support/versioning/) confirms 17.12 is the current maintained 17 patch. [Ruby's release list](https://www.ruby-lang.org/en/downloads/releases/) confirms 3.4.13 is the latest 3.4 patch. No supported stable package update was available to apply; replacing native libraries from unstable repositories, changing distro/DB major, or maintaining a custom Go helper is not a minimal supported security update.

The existing full unfiltered Trivy reports were reviewed, not regenerated or suppressed. The current official Debian JSON advisory database was fetched and joined by **source package**, not binary package name. [The complete critical/high register](release_security_findings.csv) records **262 package findings / 127 distinct image-advisory pairs**: Rails 1 critical + 126 high; PostgreSQL 4 critical + 131 high (including gosu). Every entry retains package/version, advisory, scanner fix, vendor status, exposure, mitigation and pending decision. All Debian critical/high entries remain open in their release; gosu's scanner Go fixes are not an available patched official gosu release. Medium/low/unknown/default-gem findings remain retained in the full reports and section 11, not silently cleared.

| Priority | Applicability and mitigation | Release decision |
|---|---|---|
| Both images: system libxml2 critical CVE-2026-6653 plus six high XML findings | [Debian](https://security-tracker.debian.org/tracker/CVE-2026-6653) has no stable fix. Actual Rails Nokogiri loads its packaged libxml2 **2.13.9**, separately from system 2.9-based libxml2. No supported image processing or XML ingestion endpoint exists; `image_processing`, ruby-vips and mini_magick are absent. PostgreSQL **does** link system libxml2 and supports XML SQL. Private networks/SCRAM restrict actors but do not make arbitrary SQL safe or remove XML functions from an app role. No application XML SQL call found. | Explicit residual-risk exception or hold; do not declare system XML harmless. |
| Both images: glibc high CVE-2026-146838 | libc is actively loaded. Character-conversion overflow reachability for every input/locale is not proven absent; no stable fix. Non-root Rails, private DB networking and restrictive mounts limit impact, not memory corruption itself. | Explicit residual-risk exception or hold. |
| PostgreSQL: critical SQLite CVE-2025-7458 | Installed library; the service is PostgreSQL and accepts no arbitrary SQLite/FTS/session/recover input. [Debian](https://security-tracker.debian.org/tracker/CVE-2025-7458) records the bookworm issue without a stable security fix. All four production adapters are fail-closed PostgreSQL. | Review context-limited exception; keep production SQLite disabled. |
| PostgreSQL: critical zlib CVE-2023-45853 | [Debian](https://security-tracker.debian.org/tracker/CVE-2023-45853) explicitly says affected contrib/minizip is not built into these bookworm binary packages. Raw scanner finding retained. | Vendor non-applicability evidence; no ignore file added. |
| PostgreSQL: critical Go CVE-2025-68121 and 29 high gosu findings | [Official gosu 1.20](https://github.com/tianon/gosu/releases/tag/1.20) still embeds Go 1.24.6. It switches identity/execs PostgreSQL and exits; no HTTP/TLS/mail/XML/template service or remote fetch. The [critical advisory](https://pkg.go.dev/vuln/GO-2026-4337) concerns TLS session resumption, absent from that supported startup path. PATH, passwd, entrypoint and image must remain trusted. No custom binary replacement. | Review context-limited exception; upstream replacement only when supported. |
| Other high native codecs/XML/client libraries | Per-entry register distinguishes unused decoder/display/KDC/homed/operator paths from conditional client/native libraries. curl health input is fixed loopback HTTP; production DB auth is SCRAM, not LDAP/Kerberos. Image processing stays unavailable. Libraries being linked or installed is not proof of exploitability, nor proof of safety. | Grouped review with explicit bounds; enable none of those paths without renewed security review. |

**Security admission remains PENDING, not approved by interface acceptance.** The operator must either accept the documented time-bounded residual risks for isolated staging (with fictional data/restricted access), or hold release pending vendor fixes/further hardening. Real clinical/customer data requires an explicit decision appropriate to that data. No blanket exception was inferred. Recheck vendor fixes and scan the exact images before a later authorized live rollout; any changed image requires the relevant regression/smoke/recovery checks and new archive/checksum. No fresh build is useful merely to change a tag when there are no available updates.

Local evidence is `tmp/release-preparation/`: package simulation logs, current official digest, full Debian tracker snapshot, critical/high JSON, actual loaded-library output, focused test logs, production timezone confirmation, configuration checks and release manifest. It contains a private test environment file and must **not** be shared wholesale. The committed CSV and this report contain no credentials.

### Existing timezone behavior and limitation

**PASS:** existing Rails timezone conversion and UTC persistence. The actual production image reports `config.time_zone == "UTC"`, `Time.zone.name == "UTC"` and `ActiveRecord.default_timezone == :utc`. The focused request regression submits **15 January 2026 00:15 Africa/Nairobi**, reloads **14 January 21:15 UTC**, verifies the chart displays the original local date/time and verifies same-day filters retain it; outside that zone scope the saved instant remains unchanged. Existing own-patient released-result zone/pagination checks also pass. The compact-grid and existing workspace specs passed **15 examples, zero failures on SQLite and 15 on a new isolated PostgreSQL database**. The latter container was stopped with its fictional volume retained.

**Configuration limitation:** there is no persisted per-clinic timezone, timezone environment variable or user timezone selector in this MVP. Existing timestamps follow Rails `config.time_zone` (currently UTC); OS `TZ` or a new undeclared `TIME_ZONE` value must not be presented as a supported clinic configuration. A clinic requiring Nairobi-local display must confirm its intended zone and authorize the existing Rails setting to be changed and image reverified in a subsequent narrow correction. Until then the exact deployable image is **UTC-labelled**, with UTC storage and consistent calculations. This is a decision gate for clinic-local operation, not evidence of data corruption. No new timezone system was built.

### Current release verification matrix

| Requirement | Status |
|---|---|
| Review exact Rails/PostgreSQL reports and all critical/high findings | **PASS** — complete register; no suppressions |
| Check official supported patches and stable package fixes | **PASS** — already current; no available OS upgrades |
| Vulnerability-free images / final security admission | **FAIL / PENDING APPROVAL** — unresolved findings above |
| Existing timezone conversion, persistence and date filters | **PASS** — actual image plus focused adapter request tests |
| Intended clinic-local timezone selected | **NOT VERIFIED** — deployable default UTC; clinic decision needed if another zone is required |
| Regression evidence on unchanged runtime | **PASS** — prior 569 SQLite / 575 PostgreSQL full examples retained; 15 focused examples per adapter; no full rerun necessary |
| Image archives and checksums | **PASS** — unchanged tested app archive rehashed; exact immutable PostgreSQL reference retained |
| Compose, initialization, backup/update/rollback review | **PASS locally** — existing architecture/commands retained, configuration and shell syntax checked |
| Actual VPS Docker/architecture/capacity/coexistence/ports | **NOT VERIFIED** — requires authorized VPS access |
| Actual DNS/HTTPS/firewall/secrets/SMTP/offsite recovery | **NOT VERIFIED** — checklist in existing runbook; no external deployment performed |

Staging interface acceptance does not authorize VPS access or deployment. The release package is prepared for the operator's security/timezone/infrastructure decisions. No new feature work or complete acceptance rerun is required by this report.

## 14. Authorized final MVP release — 28 December 2026

Current source adds real Property→Unit records and practice-scoped Patient measurement preferences; the prior `14eb55f` image is historical and must not be used as the current release. The final image/package reference and locally verified checks are recorded below after completion. No VPS access or live deployment is performed.

The production build context now excludes tests, development manuals and demo seed code, including their publicly known demonstration credential defaults. Pilot startup already refuses automatic seeding; the exclusion also keeps those credentials out of the transferable image. No Inventory application source, business behavior or test has changed. Fresh production initialization uses the full migration chain, not seeds or a schema load. The underlying original checkout's unrelated schema modifications remain untouched.

### Current image and evidence

- **Application source:** `79ae084c031be92769cf220d687aecc0ca53de9a` (`294f16ed87b94f3b9d008ee88a267389a024862a` implements the two authorized requirements; `18764f6` adds production-only build-context exclusions; `79ae084` preserves the existing 500-character standalone identifier limit). Subsequent documentation/template commits change no application runtime code.
- **Final image:** `smart-suite:79ae084-ruby3.4.13`, linux/amd64, Ruby **3.4.13**, Rails **8.1.4.1**, Thruster **0.1.30**. Local image/config ID: `sha256:e605afaa56e9e34ed68ce7cf2846766176cfe38aca3799ea5fab92ed6eb40de2`. No registry publication/manifest digest is claimed. Use the archive or build a separately verified candidate; never use an image ID as a registry pull digest.
- **Archive:** `smart-suite-79ae084-ruby3.4.13-amd64.tar.gz`, **193,950,006 bytes**, SHA256 `fd5e594c789f1f41f9c0f95433b89117f55aef1ab36512ad7d29c22b11b9099e`. Gzip integrity, checksum, Docker load and exact loaded image ID verified.
- **Database image:** `postgres:17-bookworm@sha256:b05ed042e6779f57c6a9b67eb475035c254a7ac8b6dfb1280491aa5bd83da3b8` (17.12). Official [PostgreSQL versioning](https://www.postgresql.org/support/versioning/) and [Ruby releases](https://www.ruby-lang.org/en/downloads/releases/) / [maintenance branches](https://www.ruby-lang.org/en/downloads/branches/) were checked on 28 December. No database major upgrade was made.
- **Local transferable package:** `tmp/final-mvp/release-package-final` in the original checkout. Includes the image/checksum, existing Compose/env/proxy/runbook files, source revision manifest and sanitized verification results. Generated images/evidence/private rehearsal databases and secrets are excluded from Git.
- **Screenshot gallery:** `tmp/acceptance-review/evidence/index.html`. Final MVP phase contains **141 unique targeted preview captures plus 30 production-image captures retained for the validation-only rebuild (identical compiled assets/templates)**, across desktop 1440×900, tablet 768×1024 and mobile 390×844. Existing **1,006 Inventory screenshots** are unchanged. This is targeted affected-page verification, not a new exhaustive suite-wide acceptance claim.

### Verification status

| Requirement | Status | Actual evidence / boundary |
|---|---|---|
| Property → Unit support | **Complete** | Real scoped units, standalone compatibility, tenant details, separate receipts/maintenance, parent totals, protected history and same-property tenant denial; request/browser/final-image checks. |
| Practice measurement preferences | **Complete** | Provider-only, practice-scoped supported identities/categories/units, availability, documented optional ranges; per-patient/sample confirmation; prospective original-unit/source/context snapshots; high/low arrows and trends. |
| Additive migrations | **Complete** | `20261228150000_add_property_units` and `20261228160000_add_clinical_measurement_settings`. Existing standalone rows retain old columns/values; deterministic compatibility units and NULL-link resolution. Unit migration is deliberately irreversible. |
| Fresh/upgrade integrity | **Complete** | Full fresh migration chains on SQLite/PostgreSQL. Exact c63a77a PostgreSQL baseline and existing fictional SQLite previews preserve every pre-existing column/row and attachment hash. The unchanged migration chain also initialized a new empty production project through the deployment command, with zero seeded accounts/users. |
| Regression / Inventory preservation | **Complete** | **585 SQLite / 591 PostgreSQL** examples, including unchanged Inventory suites and concurrency checks. Legacy-boundary reproducer corrected; lint **496 files**, eager loading, importmap audit and Brakeman **0 warnings** (one pre-existing ignore). Inventory application source/tests/screenshots unchanged; original unrelated schema diff SHA256 remains `36b4c2b87ecc80740ac0b373538f6e7489f58c7349ef5d220744c28d6a2b5f79`. |
| Final production build/content | **Complete** | Clean committed source, successful precompiled assets and runtime dependencies. No application demo-password default, test fixtures, private DB/log/env/key files or acceptance evidence in the image; final secret scan reports zero findings. |
| Production startup / workers | **Complete** | All three final-image projects: health, CSRF authentication, secure host-only cookies, foreign-host/organization and cross-application denials, assets, four PostgreSQL connections and actual background-job completion. |
| Deployment command | **Complete** | `deploy/pilot/deploy.sh`: first initialization and backed-up updates exercised locally. Existing organization/application Compose architecture, dedicated PostgreSQL, worker and private attachments retained. No proxy/firewall/VPS installation performed. |
| Persistent storage / restart | **Complete** | Original web/worker/database restarts preserve exact primary rows and attachment hashes. New unit/catalog records are included and browser-accessible after restart. |
| Backup / restore | **Complete** | All four databases, sequences, functions/triggers and attachment files restored into separate empty projects with exact snapshots. Recovered web/worker/auth/storage checks pass. Rehearsal durations are recorded in the packaged current recovery log; these are local measurements, not IONOS RTO guarantees. |
| Password recovery | **Complete** | Production-image request, generated link, reset form, persistence and single-use token checks pass for Property/Patient using process-local test mail transport. Actual SMTP delivery remains unverified. No Inventory recovery feature was added. |
| Clinic/local timestamps | **Complete** | Property/Patient request timezone uses existing `ApplicationLocalTime`, defaults to Africa/Nairobi/EAT, honors an organization timezone if already present, and stores UTC. Final-image example: 15 Jan 2026 00:15 EAT = 14 Jan 2026 21:15 UTC, with original timestamp unchanged after settings edits/restart/restore. No new timezone system or timestamp rewrite. |
| Reverse-proxy compatibility | **Complete** | Actual final-image browser checks over a loopback test HTTPS proxy with forwarded Host/scheme. Self-signed local test certificate is not evidence of public certificate validity. |
| Image vulnerability review | **Complete** | Fresh unfiltered app/PG scans and current Debian advisory data; all **262 critical/high package findings / 127 image-advisory pairs** covered by the existing [per-finding register](release_security_findings.csv). No suppressions. Both stable-repository upgrade simulations report zero available updates. |
| Security admission / real-data release | **Blocked** | Pending operator decision on residual system XML/glibc and other contextual findings below; interface acceptance is not a security exception. No unconditional production-readiness claim. |
| Actual IONOS services | **Not Verified** | CPU architecture/capacity, existing listeners, public DNS/TLS/proxy, firewall, actual secrets/SMTP, load capacity and offsite backup/restore require access and operator verification. No VPS access or deployment attempted. |

### Current security findings and remaining decisions

The final Rails image has **1 critical, 126 high, 303 medium, 411 low and 122 unknown OS findings**. Installed Ruby default-gem metadata adds one medium, one low and three unknown; no high/critical Ruby/runtime/gem finding is reported. PostgreSQL retains **3 critical, 102 high, 282 medium, 202 low and 42 unknown OS findings**, plus gosu **1 critical, 29 high, 32 medium and 4 low**. The current critical/high identities match the existing register exactly. Stable Debian update simulations find **0 upgrades**; do not replace supported base libraries or fork gosu merely to reduce totals.

- System **libxml2 CVE-2026-6653** remains installed in both images; [Debian](https://security-tracker.debian.org/tracker/CVE-2026-6653) reports no fixed package for these stable releases. Rails actually loads Nokogiri's packaged libxml2 **2.13.9**; native image processing is not enabled. PostgreSQL links system libxml2 for XML SQL. Private SCRAM/network access limits exposure but does not prove XML code unreachable after SQL injection.
- **glibc CVE-2026-146838** concerns particular character-conversion/locale paths; [stable vendor fixes remain unavailable](https://security-tracker.debian.org/tracker/CVE-2026-146838). Both services load libc. Context reduces exposure; memory-safety impact is not dismissed.
- PG's SQLite critical concerns an inactive production adapter path. The zlib critical has Debian's documented binary-package non-applicability. Retain both raw findings and their contextual assessment.
- Official [gosu 1.20](https://github.com/tianon/gosu/releases/tag/1.20) still embeds Go 1.24.6. Its TLS critical and other stdlib findings concern paths outside the trusted identity-switch/exec startup behavior; it exposes no TLS/HTTP service. No unsupported binary substitution was made.
- Every other high finding remains individually listed with exposure, mitigation, vendor status and pending decision. Restrictive mounts, dropped app capabilities, nonroot execution, unpublished DB/worker ports and private networks remain. Do not enable native upload processing or untrusted operator tools without renewed review.

**Decision required before real deployment/data admission:** accept a documented, time-bounded exception for the intended restricted staging use, or hold deployment pending supported fixes/further approved hardening. No exception is inferred. Actual SMTP, public HTTPS and recoverability through the existing IONOS offsite service must also be verified before admitting real data.

Nonblocking local notes: Bundler uses writable `/tmp` because the hardened image home is read-only; Active Storage warns that optional image processing is absent. Existing raw images/private documents work; no dependency was added to silence warnings. This host's Docker default subnet pool was exhausted; only new test-project networks received inspected unused local subnets. Existing networks/images/volumes/databases were retained. The server preflight must check its own address pool rather than copying local test subnets or pruning resources. Existing baseline schema-dump discrepancies remain outside scope; installations use migrations, never demo seeds or primary schema loading.

### Operator next steps — GitHub pull and one command

Use the existing [deployment runbook](../deploy/pilot/README.md#pull-from-github-and-run-the-selected-instance), [environment template](../deploy/pilot/instance.env.example) and [backup/restore procedure](../deploy/pilot/backup_restore.md). Configure the external instance file/secrets and existing subdomain/proxy once. Verify Docker/Compose, linux/amd64, unused loopback port, firewall/HTTPS, SMTP and offsite coverage. For all three configured stacks, plan 2–4 vCPU, approximately 8 GiB **available** RAM plus existing-service/OS overhead and 30–50 GiB free disk plus data/uploads/backups; load capacity remains unverified.

After `git pull --ff-only`, either load the checksum-verified archive (exact tested image), or select a fresh immutable candidate `APP_IMAGE` tag and add `--build` to build from the clean checkout. A server rebuild has a new digest and requires security/smoke verification; the archive checksum does not certify it.

```bash
# On the server, executed by its operator after preflight/configuration:
git pull --ff-only
./deploy/pilot/deploy.sh /etc/smart-suite/ORGANIZATION-property/instance.env --initialize
# Or, when building a NEW candidate from this checkout:
# ./deploy/pilot/deploy.sh /etc/smart-suite/ORGANIZATION-property/instance.env --initialize --build
# Repeat using the separate Patient instance.env; keep Inventory configuration independent.
```

For existing instances, use `--backup-dir /var/backups/smart-suite/SELECTED-PROJECT/NEW-RELEASE-TIMESTAMP` instead of `--initialize`. Preserve the previous env/image first. The command backs up all four databases and attachments, verifies checksums, migrates and starts web/worker. A failure leaves the selected app stopped for investigation; no volumes, historical records or migrations are reversed. See the existing rollback procedure. No live deployment is part of this work.

**Compatibility correction:** a focused failing test demonstrated that the newly introduced 200-character Unit name limit rejected previously valid 500-character standalone identifiers. The limit now matches existing Property validation; the corrected boundary passes on both adapters and the production image. No interface, schema, financial or clinical behavior changed. The 171 reviewed screenshots are retained with their actual capture-image metadata; compiled assets/templates are identical across this validation-only rebuild.


## Approved interface and hostname readiness update

| Check | Current status |
| --- | --- |
| SQLite / PostgreSQL regressions | Functionally verified: 603 / 609 examples, zero failures; existing Inventory and concurrency tests retained |
| Hostname/public-data boundaries | Functionally verified locally, including configured property/organization, tenant, invitation/recovery and forwarded-host boundaries |
| Existing records / private uploads | Functionally verified on isolated fictional copies; restart row/attachment hashes match |
| Reference gallery | Pending manual acceptance; no comprehensive visual-match or every-state claim |
| Public production information | Blocked until operator-approved content, exact IDs and hosts are configured |
| New production image | Not verified; old image excludes these source changes |
| Deployment command/configuration | Optional Property/Patient website overlay and explicit `--websites` command provided; Compose validation and hermetic command checks passed, not actual deployment |
| VPS / live DNS / HTTPS / SMTP / offsite recovery | Not verified; no access or deployment performed |

See the [existing runbook](../deploy/pilot/README.md) and [matched backup/rollback procedure](../deploy/pilot/backup_restore.md). No new application features, roles, schema migration or Inventory development is part of this update.

## Final frozen release packaging — 30 December 2026

Starting source `8ae6881`; no application features, roles, business logic, schema or
Inventory-specific source/tests are changed in this phase. The operator-approved
literal-localhost HTTP profile retains Secure/HttpOnly/SameSite=Lax host-only cookies
and CSRF origin/token checks; public deployments retain HTTPS. Cookie names include
the explicit instance identifier. Property/Patient localhost aliases select an exact
existing configured organization/property. Public mapping and source domains remain
external configuration, with no schema changes.

The authoritative current [operator handbook](../deploy/pilot/README.md) standardizes
the existing entry point for deployment, lifecycle, migrations, backups, empty-target
restore and explicitly compatible image rollback. No seeds/reset/downward migrations,
volume deletion, live DNS, VPS access or automatic Git push are authorized. The
source commit is built once for all three explicit application selections.

The generated `tmp/final-release/package/release-manifest.json`, verification report,
raw scans and per-finding residual report record actual final-image results and
pending operator security decisions. Historical `79ae084`/other earlier images above
are not the current release. This checkout began clean, including `db/schema.rb`;
only disposable databases are used for fresh/upgrade/restore verification. Secret
files, databases, attachments and image archives remain outside Git. No automatic
risk acceptance is implied by a successful build, test suite or image scan.
