# Property and Patient UI/UX refinement — 28 December 2026

Status: **ready for final manual interface review; no production deployment**. Smart Inventory is excluded: no Inventory application files were changed and all **1,006 retained Inventory PNGs** match the prior evidence manifest. No dependency, migration, role grant/definition or deployment architecture was added or removed. The original unrelated schema diff remains untouched.

## Presentation and explicitly requested behavior

- Property uses **Properties / Profile**, improved cards and contextual actions. Property tabs are Units, Maintenance, Payments, Property profile; Add tenant is visible in context. Edit property is available from card actions. The visible rent-period controls are removed and payments default to all recorded periods; existing validated period URLs still work. Add payment opens a manual receipt against an existing obligation; Create rent obligation remains a separate action. Existing allocation/locking/history rules are unchanged.
- Tenant names and Open tenant now open the existing dedicated tenant detail. Browser testing reproduced a helper collision: the tenant-home route shadowed the tenant detail helper and generated `/property/tenant.3`. Only helper naming changed; both actual URLs and their access checks remain. Scoped tenant creation, financial receipt persistence and correction history passed.
- Property manager/tenant profiles use organized personal, organization, security, Help and FAQ and sign-out sections. The tenant home uses warmer residential surfaces. Tables scroll within their containers at small sizes. Existing private-document access and property/tenant associations remain authoritative.
- Patient Home retains five shortcuts and Your updates. Patient trends/results remove redundant prose, date filters and footer links while retaining measurement units, dates, source intervals, abnormal indicators and in-chart numerical trends. Internal UUIDs are removed from ordinary identity headers; audit/correction references and necessary financial references remain available.
- Provider appointment actions and Reception use shared tables and menus; Administrator root enters the same Appointments/Reception workspace. Registration, appointment creation, check-in, intake, rescheduling and cancellation still use existing forms/transitions/permission checks. Standalone read-only appointment/encounter detail pages do not exist: menus use the existing appointment edit/details form or the relevant clinical-note history. No new record-detail workflow was invented.
- **My patients** is an explicit provider-only directory subset based on authored historical encounters, including older encounter records. An appointment booking alone does not qualify. The broader authorized directory remains accessible and unchanged in scope. Provider report metrics and administrative clinical restrictions remain unchanged.
- Flowsheet/result history stays a compact read-only spreadsheet with sticky labels/timestamps. Record observations / Record results opens a **separate grouped form**, with current local time, validated units, optional per-result source details, Notes, Save and Cancel. Single-value, empty rejection, exact-retry persistence and historical release/correction mechanisms remain in the existing service. No permanent editable column is displayed.
- MAR uses Current / Previous medication groups. Visits use Ongoing / Scheduled / Completed groups with relevant start/appointment/completion ordering and preserved history links/pagination. Staff access editing is collapsed into contextual controls without changing any roles or permissions. Practice/profile settings expose only existing capabilities.
- Both applications provide simple authenticated Help and FAQ pages by role/topic. Single-workspace login already selects its sole grant. Prominent Choose workspace controls are removed; genuinely multiple active authorizations retain a scoped switch from Profile, including authorized patient/staff identities. No organization is selected arbitrarily.

## Local time and preservation

A small controller concern applies **Africa/Nairobi (EAT)** only to Property and Patient requests, and restores the previous request/thread timezone afterwards. It respects an existing account `time_zone` if supplied by the model; the current Account schema has no such field or timezone-management UI. Inventory's timezone configuration is unchanged. Calendar dates (lease/rent dates) remain calendar dates. Appointments, queues, observations/results, chart axes, records and report periods display/use the local request zone; UTC database storage is unchanged. Existing appointment/consultation calendar-day validation now uses that local date rather than an explicitly UTC date, preserving early arrival, terminal transitions and historical immutability.

Focused regressions cover Nairobi midnight ↔ previous-day UTC, local day filtering, no timezone leakage, future-day care refusal, cross-organization historical encounter scoping, lower-privilege clinical denial, tenant profile access and the repaired tenant-link destination. Existing timestamps were not migrated or rewritten.

## Verification and evidence

| Check | Actual result |
|---|---|
| Final SQLite full regressions | **575 examples, zero failures** |
| Final PostgreSQL full regressions, including concurrency | **581 examples, zero failures** |
| Loading / lint / configured security scan | Zeitwerk passed; **487 Ruby files, zero offenses**; configured Brakeman no warnings with its existing single ignore unchanged |
| Final presentation checks | Affected request suites rerun after final markup changes; see local logs |
| Current browser rendering | **132/132 page/context states** (Property 56; Patient 76), **552 role/viewport captures**: 240 desktop, 156 tablet, 156 mobile; no console exceptions, unexpected network errors or page overflow in those cases |
| Browser workflows | **96 workflow/viewport checks**, plus three staff-menu captures; real Chrome using fictional preview data |
| Visual inspection | Contact sheets covering **486 distinct layout/workflow viewport captures**, plus full-size inspections; minor final directory/menu changes reviewed separately. Captures are not a complete accessibility audit or every CRUD/role permutation. |
| Preview restart preservation | **PASS** — 83 table hashes per application and all attachment hashes matched after restart |
| Inventory preservation | No application/screenshot changes; all 1,006 retained PNG checksums match |
| Schema/dependencies/roles | No migrations/dependencies/role changes; original schema SHA256 remains `36b4c2b87ecc80740ac0b373538f6e7489f58c7349ef5d220744c28d6a2b5f79` |

Named browser checks cover card actions, property/unit/tenant detail navigation, associated tenant creation, separate obligation/manual receipt and persisted balance after refresh, provider registration and appointment/check-in, separate observation/result forms, validated source interval/low arrow, saved history/trends, current/previous medication groups, visit ordering, patient dashboard shortcuts, unreleased-result exclusion, empty-entry validation and Cancel without a saved value. The broader rendering matrix includes manager and tenant views and all retained Patient internal permission profiles. Generated evidence contains fictional data only.

Open **`tmp/acceptance-review/evidence/index.html`** in the original checkout. The existing gallery now has a **phase selector**: Current refinement, Earlier review, Retained Inventory. Inventory PNGs were not regenerated. Current routes/roles/viewports/screenshots/status are recorded in `reports/ui-refinement-captures.json`, `ui-refinement-workflows.json` and `ui-refinement-page-register.csv`; read `reports/ui-refinement-report.md` for current limitations. Contact sheets and screenshots remain outside Git. Local private credentials, tokens, databases and orchestration are excluded from the shareable directory.

Retained fictional previews are Property `http://127.0.0.1:3371/` and Patient `http://127.0.0.1:3372/`. Start only these if needed: `docker start suite-acceptance-preview-property suite-acceptance-preview-patient`. Serve the shareable gallery with `python3 -m http.server 3369 --bind 127.0.0.1 --directory tmp/acceptance-review/evidence`. Use another unused port if occupied. Local test credentials remain privately in the original `tmp/acceptance-review/code/password`, not in the evidence package.

## Explicit limitations and approval boundaries

1. **Independent multi-unit buildings:** Property remains one rental record, optionally a named unit. There is no parent-property/Unit relationship. Existing properties are never grouped by similar names/addresses and unrelated tenants/payments/maintenance are never associated. Genuine multi-unit management needs an approved model/migration/business-rule change and is **not implemented**.
2. **Editable measurement catalog settings:** the existing catalog is a validated code catalog, not a persisted configurable practice catalog. It has no per-practice unit/default-range/availability records. The clean catalog table remains read-only; supported original units and documented patient/sample-specific ranges remain configurable in the existing recording dialog. No universal ranges or retrospective reinterpretation were introduced. Persisted catalog configuration needs separate approval for validated data-model work.
3. Existing imaging/narrative laboratory attachment repositories, full MAR administration, online payment collection and other absent modules were not added. Existing clinical notes/releases and Property documents remain accessible through their existing routes.
4. Account/profile editing is limited to the functionality already implemented; readonly personal/business information is not presented as an invented editable setting. Genuine multiple-authority selection remains available even though single-workspace chooser buttons are removed.
5. **Production packaging:** this phase delivers source/UI evidence for manual review, not a newly certified production image. The earlier `smart-suite:14eb55f-ruby3.4.13` archive does **not** contain these Property/Patient changes or the EAT request default. It must not be described as the current refined release. Rebuild/retest/rescan before deploying the refined applications in the next authorized release step. Existing deployment architecture/runbooks and residual security/VPS gates remain; no VPS access or deployment occurred.


---

## Historical acceptance and image verification — 27 December 2026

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

## Final authorized MVP additions — 28 December 2026

Scope is limited to genuine Property→Unit relationships, practice-scoped measurement preferences and operator-run Docker release preparation. Inventory application files, tests, data and screenshots are excluded from changes. The original checkout's unrelated schema diff remains separate and unchanged; this worktree's schema changes add only the authorized unit/settings tables, links and protection trailer. Existing committed Inventory schema-dump discrepancies are not silently incorporated; use the full migration chain for installation/upgrade, as the production runbook already requires.

**Complete:** 585 SQLite and 591 PostgreSQL examples passed, including existing Inventory and PostgreSQL concurrency suites; eager loading; lint (496 Ruby files); Brakeman 0 warnings with the existing single ignore. Fresh migrations passed on both adapters. Both existing fictional SQLite preview databases upgraded with every pre-existing column/row and attachment hash unchanged. An exact `c63a77a` PostgreSQL baseline with fictional tenancy, lease, receipt, condition, maintenance, observation and attachment records likewise preserved all old values/files after upgrade. Unit identity/association guards remain installed. No role grants or release rules were weakened.

**Browser evidence:** 47 distinct affected page/workflow states × desktop/tablet/mobile = 141 unique screenshots (147 capture events, with repeated catalog edit states deduplicated), with actual fictional unit creation, tenant registration/details, separate-unit receipts/maintenance, parent aggregation, catalog unit/range edits, observation/lab recording, trends, historical-unit retention and authorization denials. This is targeted coverage, not a repeat of all-application acceptance. All captures were reviewed in contact sheets; key forms/history also inspected full-size. A real second-unit context defect and tablet settings-form overflow were corrected. Previous Inventory evidence remains retained. The local gallery is `tmp/acceptance-review/evidence/index.html` in the original checkout; the latest phase is labelled Final MVP. Production-image/recovery/security results are recorded separately in the deployment readiness report; old image references do not certify this source revision.

**Final production supplement:** 30 affected final-image HTTPS-browser captures were also reviewed at all three viewports, bringing this phase to **171 unique screenshots**. All three final-image projects passed backed-up updates, actual worker execution, matched four-database/attachment restores and restart checks. See [current production readiness](pilot_deployment_preparation.md#14-authorized-final-mvp-release--28-december-2026) for image identity, security-admission blockers and actual-VPS checks.
