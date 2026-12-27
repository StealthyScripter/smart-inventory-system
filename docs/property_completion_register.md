# Smart Property workstream

Starting revision: `711b368`; working tree clean. The user explicitly approved Workstream 3 after the Patient gate. Inventory and Patient must remain functional.

## Plan

1. Preserve the existing Property/Tenant/RentEntry records and introduce explicit Property Manager membership plus independent TenantAccess, dedicated landing/sign-in/workspace selection and simple property/tenant screens.
2. Add basic leases with multiple tenant links and protected documents, maintenance requests/messages and tenant submission, then manual payment history and historical property conditions/photos.
3. Verify two application roles and ownership on every read/write/attachment; run full SQLite/PostgreSQL suites, fresh/schema/upgrade rehearsals, browser walkthroughs at 390/768/1440px, restart persistence, security and Inventory/Patient regressions. Update manuals and commit verified increments.

## Initial preservation and regression inventory

| Feature | Baseline behavior | Required action |
|---|---|---|
| Property records | Name/address create/edit/list, selected merchant account scope and optimistic lock | Preserve records; add essential metadata, detail/archive, independent Property Manager scope |
| Tenant records | Name/phone/email/active and one property; moving after rent blocked | Preserve identity/history; add essential contacts/dates and independent Tenant experience |
| Rent entries | Monthly cumulative due/paid, decimal balance, unique tenant/month, stale form rejection | Preserve totals/URLs; document receipts/adjustments without collecting payments |
| Permissions | Generic owner/admin/manager account membership | Replace new access inference with explicit Property Manager/Tenant access; grandfather only evidence-backed legacy property access |
| Leases/documents | Missing | Basic dates/rent/deposit/document history and multiple tenants; secure scoped downloads |
| Maintenance | Missing | Simple request/status/messages and optional attachments; tenant-own submission |
| Conditions/damage | Missing | Historical records, released tenant visibility and photos; no liability decisions |
| Tenant self-service | Missing | Own property/contact/lease/maintenance/payment/released condition access only |

Baseline reproduced: 473 SQLite and 476 PostgreSQL examples passed. No payment gateways, enterprise analytics, legal decisions, screening, external messaging integration or extra Property operational roles are authorized.

## Increment P1

- Baseline reproduced: 473 SQLite and 476 PostgreSQL examples passed before changes.
- Separate manager membership, tenant identity, sign-in/activation/recovery and workspace selection implemented. Existing-account invitations preserve shared passwords. New registrations create no Inventory/clinical grants.
- Additive migration retains existing Property/Tenant/RentEntry data; previous active owner/admin/manager permissions become explicit manager grants only for organizations with existing property rows. Empty legacy workspaces require an explicit operator grant, not automatic Inventory-role inference.
- Existing mixed baseline specs now explicitly sign into each application and grant Property membership. Patient signup still has no Property access; the expected result is the dedicated Property sign-in redirect rather than the old generic role denial.
- Property metadata/archive, contacts/move dates, own tenant contact updates, stale forms and audit history are retained. Lease/maintenance/payment-history/condition modules follow in the next increment.
- P1 full verification: 477 SQLite / 480 PostgreSQL examples passed; both adapters migrated successfully. Explicit grant denial, own contact projection, activation/password integrity, cross-workspace lookups and preserved core rent/stale-form workflows are covered. Full lint and eager loading passed. Module-specific browser/attachment/lease/payment/condition verification follows in subsequent increments.

## Increment P2

- Basic multi-tenant leases, retained PDF/text/image documents, released tenant lease views and linked renewals implemented. Finalized dates/tenant links are retained; existing lease terms remain in history.
- Maintenance supports staff-recorded contact channels, tenant-owned requests, manager status/resolution, append-only messages and manager-only notes/messages. All uploads pass format/size checks and use fresh multipart files, not arbitrary signed blob IDs.
- Authorized document delivery is scoped to the active workspace/tenancy. Public blob redirects, proxy representations and direct signed disk URLs are blocked for Property files; public Inventory images retain their existing behavior.
- Full SQLite **481** and PostgreSQL **484** examples passed; both adapters migrated successfully. Focused tests cover roommate leases, renewal history, private downloads, direct signed-URL bypass, mismatched property/tenant associations, rejected disguised files, atomic rollback and private maintenance messages. Lint corrected one formatting offense. Conditions, manual receipt history and final browser/persistence checks follow.

## Increment P3

- Manual rent/security-deposit charges retain the original RentEntry identity/totals, add explicit due dates and linked lease where known, and append immutable receipt/correction events. Legacy positive totals become labelled opening history with unavailable original date/staff, not fabricated receipts. Current UI receipts require dates; corrections require reasons and stale-form protection.
- Receipt service locks the charge, checks manager/currency/ownership, rejects overpayment or inconsistent history and supports exact retry tokens. Signed adjustment events retain erroneous prior totals without deleting financial history. No collection/provider/accounting integration was added.
- Historical move-in/periodic/move-out/damage/maintenance condition records, protected photos, optional documented cost and linked correction/repair follow-ups implemented. Tenant submissions bind to their own property/tenancy; released records require explicit tenant/lease association. No liability or deposit-deduction calculation is performed.
- Full suites passed: **485 SQLite / 489 PostgreSQL examples**, including competing manual receipts. Focused tests verify decimal balances, retries, corrections, stale forms, immutable SQL history, photo ownership, released/private projections and tenant-submission forgery denial. Later final verification covers the small form/landing refinements and full browser/fresh/upgrade/restart gate.

## Final browser and integrity corrections

- The real browser found that successful invitation forms needed HTTP 201 rather than a Turbo-rejected HTTP 200, and unactivated newly provisioned accounts needed a safe resend path. Existing identity passwords remain required; active access is not duplicated. Added resend, role-switch/no-fallback and one-use recovery regressions.
- The browser also found that file-field tags needed explicit multipart form encoding. Lease, maintenance and condition forms now send actual files; rendered-form assertions protect this behavior. Authorized PDF content was inspected in the browser's viewer, and downloads/photos were retrieved through scoped routes.
- Payment directory now shows tenant/property, due/received/balance/status directly. Charge-amount corrections retain their reason and before/after values in manager audit history as well as signed receipt adjustments. Expanded audit history wraps on mobile.
- Complete browser workflow passed for Property Manager and Tenant; **81 role/page/viewport checks at 390/768/1440px** passed with screenshots inspected. Private notes remained absent from tenant pages; direct management and mismatched-product routes were denied. Actual print controls dispatched through Stimulus and printable histories were generated.
- Actual test-server restart retained property, tenant/contact changes, lease/PDF, maintenance resolution/messages/photo, 500 due/200 received/300 outstanding KES and historical conditions/photos; tenant sign-in and file retrieval passed again after restart.
- Cross-application browser regressions passed: Inventory anonymous discovery/search/storefront/customer history and public image delivery; Patient physician dashboard/directory/profile/tracking/export. Private Property routes returned 404 on both other product deployments.
- Current dependency audit at ruby-advisory-db `644ef0fc535e1a3ea7f863e7c2faf649212645f7` reports no vulnerabilities. Default Brakeman remains zero warnings with one unchanged ignore; its `-A` baseline environment-variable-name warnings are reported separately. No new runtime dependency, collection gateway or external integration was added.
- Final module regressions after browser fixes: **488 SQLite / 492 PostgreSQL examples passed**; **434 Ruby files linted cleanly**. The final committed-source, security/schema and documentation checks are recorded at the completion gate below.
- Integrated verification found and separately corrected the matching pre-existing Patient pending-invitation resend defect; no clinical feature expansion was made. Two failing reproducers now pass; final combined full suites are **490 SQLite / 494 PostgreSQL**, with Property and clinical access/credential preservation retained.

## Property completion gate

Starting revision: `711b368` (clean tree, explicit user approval after Patient). Property implementation milestones: `0156d9b`, `4b02029`, `55ffeae`, `1991085`; ending integrated implementation revision: `03e99cf`, which also contains the separately tested Patient resend correction. Gate documentation is committed afterward. The deployed production revision was not accessed or changed.

| Required area | Implemented and verified | Boundary / remaining limit |
|---|---|---|
| Roles/isolation | Property Manager and Tenant only; explicit grants/workspace switching, activation/recovery/revocation, organization and own-tenancy scoping | No operational owner/admin/employee/clinical role; new registration adds no generic membership |
| Property records | Stable identifiers, type/address/unit/responsible contact/occupancy/description/notes, add/edit/detail/search/archive and related history | Occupancy is a documented manual status, not inferred or forecast |
| Tenant records | First/last/full legacy name, contacts/emergency contact, property/move dates/status/notes and own permitted contact updates | Moving a tenancy with recorded rent/lease/maintenance/condition history is blocked; use a new tenancy |
| Leases | Basic dates/rent/deposit/due day/status, multiple tenants, retained documents, linked renewals/expiration/termination/history | No e-signature or automatic legal document/late-fee generation; finalized dates/tenant links retained |
| Maintenance | Staff contact-channel recording, tenant requests/photos, assignment/status/resolution and append-only messages | Internal notes/messages hidden from tenants; no contractor/external communication integration |
| Manual payments | Rent/deposit charges, dates/method/reference, exact cumulative balances and immutable receipts/signed corrections, reason/audit/stale protection and retry locks | No collection/gateway/bank connection, advanced accounting or automatic late fees; legacy unknown receipt dates/staff remain unavailable |
| Conditions/damage | Move-in/periodic/move-out/damage/maintenance history, areas/fixtures/descriptions, photos, repair follow-ups/status/cost and explicit release | Corrections append history; no liability finding or deposit-deduction calculation |
| Tenant workspace | Own property/contact, released lease/document downloads, own maintenance/messages/photos, payment balances/history, released condition records and own damage reports | Other tenants, unrelated properties, internal notes and management actions are denied on the backend |
| Files | Authenticated ownership/release checks, retained uploads and direct public/signed URL denial for Property files | PDF/plain text/PNG/JPEG/WebP, maximum ten files per upload and 10MB each; no conversion or malware scanning service added |
| Simple experience | Seven Manager navigation areas, searchable/status-filtered tables, basic counts and native forms | No enterprise analytics, forecasting, complex tenant portal, new frontend framework or speculative infrastructure |

### Actual verification

- Final full suites: **490 SQLite / 494 PostgreSQL examples, zero failures**, including Inventory, Patient and Property authorization/workflow coverage and four PostgreSQL-only concurrency examples. Original tests were retained; mixed baseline fixtures explicitly grant/sign into their application contexts.
- Final committed-source `03e99cf`: complete fresh SQLite migrations and all **490** tests passed in an independent source directory with its own standard test database. A new PostgreSQL database completed the full migration chain through `20261224110000` and all **494** tests.
- Latest Ruby-schema loading passed on both adapters with **30 focused examples each**, covering Property/clinical access, immutable SQL history, private documents and financial consistency. Fresh migration chains were exercised independently of schema loading.
- Upgrade from committed `711b368`: fictional legacy Property/Tenant/rent records retained **500 due / 200 received / 300 outstanding KES**, with unchanged identities and explicit unknown-date/staff opening history. Inventory product and Patient observations, treatment plan, invoice/payment/balance and both history protections were preserved on SQLite and PostgreSQL. Inventory-only membership was not copied into a Property grant.
- Browser: complete Manager/Tenant workflow plus **81 role/page/viewport checks at 390/768/1440px**. Screenshots and actual PDF viewing were inspected; PNG decoding, keyboard tab order, expanded audit wrapping and real Stimulus print actions passed. Existing/private/mismatched-product route checks and tenant private-note absence passed. This is not a claim of certified accessibility testing.
- Actual server restart: reauthentication and retrieval of tenant contacts, lease PDF bytes, maintenance resolution/messages/photo, receipt history/300 KES balance and historical condition photos passed.
- Cross-application browser regressions: Inventory anonymous search/storefront/customer history/public image and Patient physician/profile/tracking/CSV passed. The separately reproduced Patient portal/staff resend correction was also exercised through real activation/sign-in in the browser.
- Security: dependency audit against advisory database `644ef0fc535e1a3ea7f863e7c2faf649212645f7` reported **no vulnerabilities**; importmap audit reported no vulnerable packages. Default Brakeman: **0 warnings / 1 unchanged existing ignore**. `-A` continues to report the **2 pre-existing Stripe environment-variable-name false positives**; no suppression or payment-provider modification was added.
- Rails eager loading passed, **434 Ruby files linted cleanly**, and diff/documentation checks passed. New test databases, logs, generated audit dependencies, PDFs, photos and browser artifacts were kept out of commits; all demonstrations were fictional.

### Operator limitations

Production DNS/TLS, SMTP delivery, S3/object-storage deployment, production migration/backup/restore and the deployed version were not accessed or certified. Disk-backed files were verified locally and persisted across restart. Expired/inactive access must be explicitly reviewed; known empty legacy installations need the documented operator bootstrap rather than automatic cross-app role inference. These limits do not add payment collection, legal advice or enterprise Property features.

The authorized Property workstream is complete and independently verified. All three sequential application gates have now been delivered; the consolidated register records scope preservation and final evidence.

Final cross-suite verification: committed `03e99cf` passed complete fresh-source **490 SQLite** and fresh-chain **494 PostgreSQL** examples; latest schema loading passed **30** focused examples on each adapter. Actual Patient portal/staff resend browser activation/sign-in and old-link rejection were verified after the narrow correction, in addition to the Property/Inventory/Patient browser evidence above. See [the consolidated suite register](suite_completion_register.md) for final counts and operator limits.

## Property Manager contextual interface — 27 December 2026

Starting `93d1b78`, implementation `2df65fb`: Projects/Profile manager navigation, searchable property cards with three persisted summary metrics, property and unit context headers/tabs, direct scoped tenant/lease/condition/payment/maintenance records, contextual forms and a navy/blue responsive theme. Existing tenant navigation, organization grants, manual financial services, private documents and immutable history remain. All original routes are retained.

The database has one rental record per Property and no independent building/unit relationship. Units therefore exposes that same record; no grouping, ownership, individual assignments or additional units are inferred. Missing legal owner/assigned-manager fields and unsupported prototype actions are documented in the [contextual workspace register](property_workspace_register.md).

Verified **550 SQLite / 556 PostgreSQL examples, zero failures**, 475 lint-clean Ruby files, eager loading, zero default Brakeman warnings/errors, importmap audit and diff checks. Actual Chrome Manager/Tenant workflows, PDF/photo uploads and private downloads, 56 responsive role/page/viewport cases and restart preservation of 12 Property tables/eight attachment contents passed. Prior migration-chain evidence remains historical; no migration was required or introduced. The pre-existing schema diff remains untouched and excluded. See the linked register for exact evidence, limitations and source references. No Inventory/Patient implementation or production deployment changed.
