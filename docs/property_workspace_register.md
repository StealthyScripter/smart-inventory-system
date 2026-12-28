# Property Manager workspace reorganization

Starting revision: `93d1b78` on `main`. Scope is the authorized Property Manager navigation and presentation reorganization. Existing Property data, financial services, lease rules, tenant access and history protections are retained. No model, migration, dependency, Inventory implementation or Patient implementation is changed. The pre-existing `db/schema.rb` diff is preserved and excluded.

## Design and navigation

The approved [Property Manager prototype](https://smart-property-manager-workspace.lightactor64.chatgpt.site), Sites version 1/source `2eabb7359ff7a9a50ae8ace5f23edacb2c0391cf`, was inspected from its authorized source and rendered locally at desktop and mobile sizes. The hosted prototype was neither changed nor published. The Rails workspace follows its sidebar, three-card Projects summary, property cards, consistent context headers, horizontal tabs, direct tables and simple forms, with a navy/blue theme, cool-gray surfaces and meaningful status colors. Tables and tabs scroll within their containers on small screens.

| Context | Navigation / reused records |
|---|---|
| Manager | Projects, Profile; the existing manager entry redirects to Projects. Multiple authorized workspaces still require the existing explicit selector. |
| Projects | Searchable cards and 25-record pagination; total authorized property records, occupied records / all records, new maintenance requests; Add Property uses the existing form. Archived records remain accessible and labelled. |
| Property | Property profile (default), Units, Maintenance, Payments. Consistent property identification, responsible person, explicit occupancy, period summaries and immediately visible new requests. |
| Unit | Tenants (default), Condition, Lease, Payments, Maintenance. Existing contact/history/detail forms, private lease files, linked renewals, immutable inspections/photos/follow-ups, manual receipt history and the same maintenance records. Back navigation returns to the parent's Units tab. |
| Profile | Existing identity and organization information, workspace selection, recovery, sign out and existing manager invitation/revocation controls. Last-manager protection remains enforced. |

All original routes remain. Context parameters control navigation only, never authorization. The active explicit Property membership and organization scope authorize every record; foreign context is rejected. Save/receipt/message/renewal/follow-up actions keep the canonical property context. Tenant pages retain their existing interface, own-record projections, release controls and private-file authorization.

## Definitions and preservation

- Existing `Property.occupancy_status` is authoritative: occupied and vacant are explicit; unknown is never silently treated as vacant. Current tenant records require both `active` and active status; tenant status does not rewrite occupancy.
- New maintenance means `submitted`; Pending groups `acknowledged` and `in_progress`; Completed groups `resolved` and `closed`. These are display groups, not new stored statuses. All existing transitions, resolution dates/notes, messages and audit history remain. Profile shows the latest ten submitted requests; the complete filtered, paginated log remains one click away.
- Payment periods select the existing charge month (current month by default, or All periods). Rent due and received are sums of the filtered rent obligations and their cumulative recorded receipts; outstanding uses those same amounts. Deposits remain separate charge rows, excluded from rent cards. This is neither cash-receipt-date accounting nor payment collection. Tables show tenant/unit balances, existing receipts and corrections; no automatic obligations or duplicate records are created.
- One active lease supplies the documented monthly rent. Missing rent is Not recorded; multiple active leases are explicitly labelled rather than arbitrarily selecting or adding rents. Existing co-tenant lease associations and historical tenant records remain supported.
- Condition follow-ups append records; finalized lease dates, attachment contents, signed payment events and private notes retain existing safeguards. Manager maintenance audit details are not exposed to tenants.

## Prototype discrepancies: existing data cannot support these elements

- The database has **no separate building/project-to-unit relationship or Unit model**. Each existing Property is already one rentable record, optionally with `unit_number`. Projects therefore lists these records, and Units exposes that same record as a single rental space (Whole property when no unit number exists). Property and unit workspaces share its identifier; they do not create or infer parent/child records. Independent Add Unit, aggregate multi-unit buildings and separate common-area identities were not invented. Names/addresses are never used to infer grouping.
- Property membership is organization-wide, not an individual assignment list. Managers see only records in their explicitly selected authorized Property organization; no new per-property role or assignment system was added.
- Structured legal owner and individually assigned manager fields do not exist. These show Not separately/individually recorded; `responsible_person` and the management organization are labelled by their actual source. Unit type uses the existing property type; no bedroom/category fields were invented.
- A maintenance request with no tenant association is labelled accordingly; this is not proof of a common-area location. No separate common-area hierarchy was introduced. Property and unit logs display identical request identities.
- Profile reuses the available identity, recovery and organization access mechanisms. No new general profile editor, organization settings engine, tenant portal or online payment function was added.

## Verification

Final automated, actual browser, persistence and security evidence is recorded in the completion gate below. Local scripts, fictional data, logs and screenshots are ignored under `tmp/property-workspace`; none is committed. This local verification does not constitute production approval or exhaustive accessibility certification.

### Completion gate — 27 December 2026

Implementation commit: `2df65fb`; starting commit: `93d1b78`. Final completion/traceability documentation follows in Git history. The authorized interface work stops here.

| Check | Actual result |
|---|---|
| Full regressions | **550 SQLite / 556 PostgreSQL examples, zero failures**. Eight contextual workspace cases were added to the 542/548 baseline. Existing Inventory, Patient, Property history, receipt concurrency and private-file coverage remains intact. Only the obsolete manager overview expectation changed to the authorized Projects redirect. |
| Request coverage | Projects navigation/search, all four property and five unit tabs, no writes during navigation, identical maintenance identities, status/text filters, explicit occupancy including unknown, rent/deposit separation, period validation at both levels, scoped forms/contextual save, foreign organization/context denial, tenant denial and other-product deployment denial. |
| Actual Chrome workflows | Manager entry, property creation, scoped tenant creation/contact edit, direct tenant details, shared maintenance request/property New listing, resolution and audit history, manual obligation and partial receipt with KES 500 due / 125 received / 375 outstanding. Lease creation with real fictional PDF upload/private download, linked renewal form, condition/photo recording and append-only follow-up also passed. An unrelated tenant was denied the new private lease document. |
| Responsive/prototype | **56 distinct role/page/viewport cases**: 33 primary manager cases at 390/768/1440px, 18 contextual detail/form cases and five unchanged tenant mobile pages. Document overflow assertions passed. Approved prototype Projects/property/unit desktop and mobile renders and representative Rails screenshots were inspected; structural differences caused by unavailable existing data are listed above. |
| Restart/preservation | The owned Property preview was stopped and restarted against the same isolated UAT database. Exact values across **12 Property tables and eight attachment checksums** matched. Fresh Manager/Tenant sign-ins retrieved records, balances, leases and private PDF content. All original immutable condition, payment-event, document and lease-association rows matched the pre-walkthrough backup. SQLite integrity and foreign-key checks passed. |
| Static/security | **475 Ruby files lint clean**; Zeitwerk and diff checks pass. Default Brakeman: zero warnings/errors with the unchanged existing ignore. All-checks retains only the two existing environment-variable-name findings in the untouched Stripe stub. Importmap audit: no vulnerable packages. No dependency change or new suppression; Ruby dependency audit was not rerun for this dependency-free UI change. |
| Documentation | User/developer/agent manuals, manual walkthrough, Property/suite completion registers and four explicit traceability entries updated. Local documentation links checked. No credentials, databases, uploads, screenshots, logs or generated dependencies committed. |
| Schema/scope | No model, migration, financial/occupancy/lease engine, Inventory or Patient implementation changed. The initial `db/schema.rb` bytes are preserved and remain uncommitted. Complete migration chains were not rerun for this migration-free UI change; prior adapter migration/upgrade evidence remains in the suite register. No production deployment. |

Browser harness selector/identifier/case mistakes and a concurrent screenshot timeout were corrected; affected checks were resumed against the saved fictional records without reseeding. They are not unresolved application defects. Final invalid-period handling is covered at both property and unit levels. No blocking defect remains in the authorized supported workflows. Separate building/unit data, individual property assignments, legal-owner fields and unavailable profile editing remain explicit prototype discrepancies, not simulated functionality. Production hosting/secrets/HTTPS/mail/workers/storage/backup certification and exhaustive accessibility/load testing remain outside this local gate.

## Professional presentation refinement — 28 December 2026

The latest presentation/behavior requirements supersede earlier prototype column/navigation/timezone descriptions. See [the consolidated current register](acceptance_review_register.md) for the exact changes, passing regression/browser evidence, EAT request handling, preserved permissions/history and the explicit multi-unit/configurable-catalog gaps. No Inventory changes, dependencies, migrations or role changes. Ready for final manual review, not a rebuilt production-image certification.

## Authorized multi-unit completion — 28 December 2026

The latest explicit user authorization supersedes this register's earlier single-record limitation. Property now has real `PropertyUnit` records, scoped to the same organization and parent property. Managers add/edit units from the existing Units table; each has a stable identifier, occupancy and optional monthly rent. Unit pages retain Tenants / Lease / Payments / Maintenance / Condition records. Tenant names open their existing personal-information route. Parent payment and maintenance tabs aggregate the parent records once; unit pages scope to the selected unit. Owner/Manager membership behavior and tenant portal permissions are unchanged.

Migration `20261228150000` adds one deterministic compatibility unit per existing standalone property, retaining original historical association columns/values. Legacy NULL unit links resolve to that default unit. New records bind to their selected unit; composite foreign keys reject cross-property/account links. Historical links and unit identities cannot be reassigned or deleted. An unused implicit standalone unit is reused when the first named unit is added; an occupied historical unit remains preserved. Independent old properties are never regrouped by address/name. Rent settings do not create obligations or change existing balances; existing payment posting services remain authoritative. The migration is intentionally irreversible; recovery uses a matched backup, not destructive rollback.

Verification evidence and outstanding production checks are consolidated in [the acceptance register](acceptance_review_register.md) and [deployment readiness report](pilot_deployment_preparation.md).
