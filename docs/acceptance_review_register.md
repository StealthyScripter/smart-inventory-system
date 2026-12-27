# Final interface and pre-deployment acceptance register — 27 December 2026

The approved compact Patient correction and demonstrated responsive defects are resolved. The final runtime revision is `14eb55f22d5aafdfc3ef088d9c0313246fdf9b2d`. Production-image startup, workers, isolation, matched backup/restoration and restart preservation passed locally. **This is a qualified readiness result: exhaustive browser interaction acceptance and release-security acceptance are NOT VERIFIED. No VPS deployment is authorized or performed.**

## Evidence and coverage

The shareable evidence directory is `tmp/acceptance-review/evidence/`; open `index.html`. It contains screenshots, the standalone filterable gallery, complete route/role inventory, acceptance cases, named workflow results, defect register and production checklist. Credentials, token files, databases, secret directories and orchestration scripts are excluded. Generated evidence is intentionally outside Git.

| Application | Identified page/context definitions | Desktop pages rendered | Authorized desktop page/role cases rendered |
|---|---:|---:|---:|
| Smart Inventory | 97 | **97/97** | **730/730** |
| Smart Property | 54 | **54/54** | **91/91** |
| Smart Patient | 73 | **73/73** | **138/138** |
| Total | **224** | **224/224** | **959/959** |

The source inventory inspects routes, controllers/inherited filters, policies, navigation, models/services, templates and existing manuals. It starts from **199 GET endpoints / 186 controller-action pairs**, excludes four framework/infrastructure actions, groups route aliases, and adds contextual tabs, recording, trends, expanded controls and empty states. The resulting inventory has **224 user-facing page/context definitions (including barcode/QR visual documents) plus three binary download definitions**. Binary download roles add 16 cases: **975 identified page/download-role cases** altogether. Aliases are listed; each alias URL is not separately certified.

All **672 distinct page-layout/viewport combinations** have captures at desktop **1440×900**, tablet **768×1024** and mobile **390×844**. Final unique-layout contact sheets were visually inspected, with full-size inspection of important corrections and clinical states. Every authorized role has desktop captures. Role-specific screenshots are supplied; every screenshot was not separately inspected full-size, and viewport screenshots do not certify all below-the-fold content or accessibility. Rendering, named workflow verification and visual review are recorded separately.

`reports/implemented-page-role-inventory.csv` and its JSON counterpart contain every identified page/download, canonical and role-specific route, source controller/action, role/access profile, viewport coverage, functional status, visual status, screenshot references and outstanding limitations. `page-inventory.json` retains aliases and the full role/permission source inventory. `reports/acceptance-cases.json`, `functional-test-register.json`, `defect-register.json` and `production-readiness-checklist.json` form the consolidated detailed register.

**100% page-render coverage is not 100% interaction coverage.** Every action, search/sort/filter/pagination combination, archive operation, create/edit form and permission permutation was not executed in a browser for every page/role. Those exhaustive functional statuses remain **NOT VERIFIED**; the named real-browser workflows and full adapter suites below are the actual evidence. Do not substitute HTTP 200 or screenshot creation for functional acceptance.

## Implemented roles and boundaries

| Application | Existing identities inspected/tested |
|---|---|
| Inventory | Owner, business administrator, Manager, catalog/inventory/order/service managers, support staff, Employee, viewer; customer and guest; retained platform admin/regional/location/department/employee/client/guest roles; individual and enterprise merchants, legacy supplier links and multiple-workspace selection. Account permissions remain distinct from platform roles. |
| Property | Property Manager membership, presented through the existing Owner/Manager operational accounts, and independent Tenant access. No granular manager assignment or new Unit model. |
| Patient | **Physician/Provider, Administrator, Patient** presentation only. Existing physician/administrator/receptionist/triage/billing permission profiles and PatientAccess were preserved; internal administrative profiles are recorded under Administrator in the gallery. No new clinical role or chief-provider experience. |

Public/company/application landings, authentication/activation/recovery pages, retained back-office routes, detail/create/edit forms, contextual property/unit and patient tabs, reports, catalog/storefront/cart/order pages, expanded sections and representative empty/error states are inventoried. Unavailable prototype functions are recorded, not implemented: Intake & Output types, imaging repository, structured allergy/sex modules, medication administration engine, screening/vaccination modules and clinical messaging. Existing notes, history, medication documentation, release, billing and attachments remain authoritative. Inventory general compose-new messaging/live payment collection and deferred Property features were not invented. Redundant Marketplace Listings navigation and the Products Marketplace column were not restored.

## Corrections and actual browser workflows

| Finding | Severity / outcome | Commit |
|---|---|---|
| Permanently displayed per-row unit/source-range forms crowded the clinical spreadsheet | Important — **RESOLVED**: compact value column, hidden existing metadata, one optional shared details dialog, final Notes row; read-only historical values and original-unit/range provenance retained | `61014ca` |
| Joined observation rows truncated distinct date pagination and hid older history | Blocking — **RESOLVED**: failing reproducer, minimal distinct-timestamp query correction in staff and released own-patient grids; twelve dates then remaining dates accessible | `61014ca` |
| Mobile merchant navigation stretched into unused space | Important — **RESOLVED**: natural-height navigation row, flexible content | `b09d17e` |
| Unavailable analytics values overflowed tablet cards | Important — **RESOLVED**: textual unavailable values fit existing cards | `b09d17e` |
| Retained back-office sidebar compressed phone content | Important — **RESOLVED**: existing navigation above full-width content at the existing breakpoint | `14eb55f` |
| Patient tables compressed names into one-character lines | Important — **RESOLVED**: readable minimum table width within existing scroll containers | `14eb55f` |

Named actual-Chrome workflows passed: multi-product POS before submission and completed receipt, exact retry returning the same receipt, receipt refresh; procurement before/after receiving and inventory updates; receiving/issuing, paired transfer, reservation/release without on-hand changes, complete physical stocktake posting, expense correction history; Property/project/unit/tenant navigation, maintenance resolution visible to the tenant without internal notes, partial manual receipt/balance; real multipart maintenance attachment upload, authenticated bytes, anonymous file denial and attachment/database preservation across restart; Administrator check-in and waiting queue; Patient appointment request and actual update; single-observation recording, empty rejection, Cancel, refresh, older columns, in-chart numerical trends; laboratory recording with a documented confirmed interval, red low arrow, exact retry deduplication and exclusion of the new unreleased value from the patient portal. All three viewport grids passed two-axis sticky-header/label checks. Browser downloads passed **16 authorized cases plus one lower-privilege export denial**.

Final page captures report **no JavaScript console exceptions or unintended page horizontal overflow**. Intended horizontal table/grid scrolling remains. Expected permission denials and deliberate validation failures are not application errors. Stronger clinical history, correction/release, organization isolation, financial/stock consistency and concurrency protections remain covered by the complete adapter suites and final-image runtime checks. Provider-specific/authorized-patient reports and operational-only Administrator reports retain their existing request regression coverage; dashboard metric cards were not restored.

The current prototype URL encountered a browser security challenge. Comparison used the previously saved approved prototype source **`d7165c00132600d4393c0528fa38033f22759d3c`** and retained reference screenshots. Live-site revalidation is **NOT VERIFIED**, and no pixel-perfect certification is claimed.

## Regression and production verification

| Check | Result | Evidence |
|---|---|---|
| Full SQLite suite on final revision / Ruby 3.4.13 | **PASS — 569 examples, zero failures** | `accepted-revision-sqlite.log` |
| Full isolated PostgreSQL suite on final revision | **PASS — 575 examples, zero failures** | `accepted-revision-postgres.log`; includes adapter concurrency cases |
| Zeitwerk / RuboCop | **PASS** | Eager loading successful; 482 Ruby files, no offenses |
| Configured Brakeman / importmap | **PASS** | Zero configured Brakeman warnings, existing single ignore unchanged; importmap reports no vulnerable packages. Unfiltered `-A` also records existing constant-name false positives; no suppression added. |
| Actual production-mode image/browser | **PASS** | 51 desktop/tablet/mobile smoke cases across all applications and the three Patient views, using a loopback HTTPS rehearsal proxy; assets and authentication passed |
| Empty-only auxiliary initialization and explicit primary migrations | **PASS** | Three newly created per-application PostgreSQL projects; no db:prepare/setup/seed or destructive-task bypass |
| Separate production workers | **PASS** | Existing queued job completed per application; Inventory timed stock hold expired; repeated on restored projects |
| Matched recovery / restarts | **PASS** | Twelve databases and three attachment bundles restored to new empty recovery projects; rows, sequences, functions, history triggers and file hashes match; source and restored authentication/workers passed; database/web/worker restarts preserve business data |
| Organization/application isolation | **PASS** | Six projects with independent secrets, private DB networks and volumes; restricted DB roles, loopback-only web, no DB/worker publication; foreign cookie/password rejected, correct-credential cross-network DB connection denied, renamed Inventory cookie rejected by Patient |
| Full exhaustive browser interaction acceptance | **NOT VERIFIED** | Named workflows and full render coverage are not every action/CRUD permutation |
| Scan executed / vulnerability-free image | **PASS / FAIL** | Actual final image scanned; findings remain, see below |
| Security admission / actual VPS environment | **NOT VERIFIED** | No blanket security acceptance, VPS access, external TLS/SMTP or provider recovery certification |

Local harness interruptions were corrected without changing the applications: wrong one-off port override (existing Compose uses 3000), preview fixture rerun guard, stale first-line snapshot parsing in append-only logs, and exhausted automatic Docker address pools. Restored Inventory matched the **latest** quiesced snapshot exactly. Unused explicit subnets were used only in ignored local recovery overrides; production Compose was not changed. Browser/runner memory pressure was resolved by sequential work and closing task browser contexts. Failed attempts remain in private raw evidence; final outcomes above refer to successful repetitions.

## Final image and deployment boundary

- Runtime source: `14eb55f22d5aafdfc3ef088d9c0313246fdf9b2d`; Ruby **3.4.13**, linux/amd64.
- Image: **`smart-suite:14eb55f-ruby3.4.13`**; local image/config digest **`sha256:9e88c1b5b6470d5b3276945b41ee10ece95125efdf87ca92f8c19427e7b127ff`**. No registry manifest digest exists because no image was published.
- Archive: `tmp/acceptance-review/smart-suite-14eb55f-ruby3.4.13-amd64.tar.gz`, **194,198,704 bytes**; SHA256 **`7044eb6a9fcd951254b8a6aebb8027455865042badfd64f741943504dbb4cb18`**; portable sibling `.sha256` file.
- Final scan: Debian OS **1 critical / 126 high / 303 medium / 410 low / 120 unknown**; installed default-gem metadata **1 low / 1 medium / 3 unknown**. The critical OS entry is libxml2 `CVE-2026-6653`, with no fixed Debian package reported. Existing active/inactive-library/context triage remains in [the production report](pilot_deployment_preparation.md). Scan completion is not vulnerability clearance.

Genuine remaining admission gates: security review of residual findings, actual IONOS capacity/architecture/coexistence, approved domains/proxy/TLS/firewall, real SMTP and offsite recovery policy, plus user review of the qualified acceptance evidence. Existing image-variant and Bundler-home warnings, low-contrast retained back-office icons and broader accessibility/load checks are nonblocking recorded limitations. Deferred functionality stays deferred.

Use the existing [deployment runbook](../deploy/pilot/README.md) and [backup/restore guide](../deploy/pilot/backup_restore.md); no competing deployment guide was created. Production rehearsal services are stopped; their images, containers, networks, volumes and fictional databases remain. No Docker resources or existing databases were deleted. The unrelated original `db/schema.rb` diff is unchanged (SHA256 `36b4c2b87ecc80740ac0b373538f6e7489f58c7349ef5d220744c28d6a2b5f79`). No dependencies, migrations, roles or deployment architecture were added.

## Open the gallery and run the retained local previews

From the original repository root:

```bash
python3 -m http.server 3369 --bind 127.0.0.1 --directory tmp/acceptance-review/evidence
# Open http://127.0.0.1:3369/ or open evidence/index.html directly.
```

Use another unused loopback port if 3369 is already occupied by the retained review server. The gallery embeds its metadata and also works through `file://`; retain its adjacent screenshot/report directories.

```bash
docker start suite-acceptance-preview-inventory suite-acceptance-preview-property suite-acceptance-preview-patient
# Inventory: http://127.0.0.1:3370/
# Property:  http://127.0.0.1:3371/
# Patient:   http://127.0.0.1:3372/
```

These are **fictional SQLite development previews**, not production architecture or VPS certification. They bind the isolated main worktree at `tmp/production-image-verification/release` and dedicated acceptance volumes. They intentionally start the server only, without fixture reruns. Fictional identities include `owner@example.test`, `manager@example.test`, `customer@example.test`, `provider@example.test`, `administrator@example.test`, `patient@example.test` and `tenant@example.test`, as applicable per application. The generated local credential is retained privately in `tmp/acceptance-review/code/password`; it is excluded from the gallery/package and must not be shared. Production-mode startup and migration commands remain in the deployment runbook.
