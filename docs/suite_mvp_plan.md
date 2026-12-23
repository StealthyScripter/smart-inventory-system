# Smart Business Suite MVP delivery plan

**Proposed plan • 22 December 2026 • Application baseline c83cbec plus local setup and documentation changes**

**First release target — an Inventory pilot.** Each application owns its transactions, identities and storage independently. There are no cross-application links, transfers, shared balances or runtime dependencies. Reusable source code must run independently inside each application. The existing [user manual](user_guide.md) describes today's application.

## Scope and estimates

**D04 decision, 22 December 2026.** For expiry-tracked products, allocate physical units by earliest eligible expiry first (FEFO). Block expired and quarantined lots. Hold unknown expiry for review. Cost each issue from the oldest remaining receipt cost layers first (FIFO). Keep physical lot selection independent of financial cost selection. The FIFO decision replaces the weighted-average proposal and its example in AC-INV-03.

**D05 decision, 22 December 2026.** Merchant confirmation requires full stock for every pending order line and immediately reduces physical stock. Partial fulfillment is allowed after confirmation. Cancellation restores only the outstanding quantity. A later shipment cannot deduct the confirmed stock again. This decision supersedes the shipment timing proposed in the source package.

Source package: `Smart_Business_Suite_MVP_Specifications_v1.0.zip`, documents 01–08 and CSV. The [working feature register](mvp_traceability.csv) retains the supplied IDs and statuses. All 187 IDs, titles and selections matched document 02. All 139 included rows matched the proposed phase and an acceptance scenario in document 08. The 38 module scenarios each need feature-level tests. None of these matches establishes implementation.

| Area | Included | Excluded | First use |
|---|---:|---:|---|
| Common | 19 | 7 | Inventory, then independent adoption |
| Inventory | 45 | 17 | First pilot |
| Property | 34 | 12 | Second pilot |
| Patient | 41 | 12 | Synthetic-data evaluation first |
| Total | 139 | 48 | 138 online features plus C26 offline |

The package estimates **10–15 developer-weeks through Inventory** and **34–54 for the suite**, sequentially. Re-estimate after F0 using measured migration complexity, team capacity, pilot size and review lead times. These ranges exclude extensive compliance work and unrestricted offline operation.

## First execution cycle · F0 · 2–3 developer-weeks

| Order | Owner and work | Evidence required to proceed |
|---|---|---|
| 1 | Engineering records the working diff, dependencies, routes, scheduled tasks and current CI results. Run the [developer checks](developer_guide.md#verify-and-maintain) in isolation. | A reproducible baseline, exact revision, failures and owners. The earlier 337 passing SQLite examples and eager-load check are regression evidence only. |
| 2 | Operations rehearses restoration of a consistent database and attachment backup in isolation. Product identifies pilot sites and representative volumes. | Restore duration, counts, accessible sample attachments and a rollback rehearsal. Keep original records untouched. |
| 3 | Engineering maps User → membership → Account → MerchantProfile → Supplier and compares SupplierUser links. Inventory lead reconciles stock, historical moves, open carts, orders and payments per merchant. | Every record maps to one owner or an exception list. Block affected migration until ambiguous records are resolved. Never infer direction from an absolute adjustment quantity alone. |
| 4 | Product and engineering classify each existing feature as keep, adapt, isolate or retire. Trace excluded routes through forms, jobs, callbacks, files, reports and data retention. | A dependency map for all 48 exclusions, owner decisions on open transactions and explicit negative tests for exposed features. |
| 5 | Product, engineering and operations approve D01, D14 and D15 below and define acceptance fixtures for the first site. | Signed pilot scope, data dictionary, test fixtures, recovery targets and revised estimate. |

### F0 rehearsal evidence

On 22 December 2026 the local demo database was copied with SQLite `VACUUM INTO`. The copy passed integrity and foreign key checks. Row counts matched across 41 tables. The [read-only audit](../app/services/inventory_readiness_audit.rb) found 9 products, 30 stock levels, 3 movements, 5 locations without an account, 1 open order and 1 pending payment. No invalid stock quantities or conflicting product owners were reported. Do not assign shared locations automatically. Confirm ownership, open commitments and physical counts with the pilot operator before cutover. A database copy alone does not verify attachment restoration.

Baseline checks passed 337 examples and Zeitwerk. RuboCop reported no offenses and Brakeman reported zero active warnings with one existing suppression. This SQLite rehearsal leaves PostgreSQL concurrency, operational recovery, regional and pilot decisions open.

### F1 merchant location rehearsal

On a separate SQLite copy the five legacy sites produced 23 merchant-specific sites, one per distinct site and merchant represented in balances or movements. All 30 balances and 3 movement histories matched their source records after mapping the location IDs. Users, products, orders, order items and payments matched exactly. The five original sites remain for historical staff assignments and have no stock on the rehearsal copy. Assign staff separately after ownership review. The running development database was not split.

To repeat, create a fresh SQLite snapshot in `tmp/f1-rehearsal.sqlite3` using SQLite backup or `VACUUM INTO`. In a separate shell set `RAILS_ENV=test` and `DATABASE_URL=sqlite3:tmp/f1-rehearsal.sqlite3`. Run `ruby bin/rails runner "puts JSON.generate(LocationSplitRehearsal.call)"` and keep the returned location map private. An ambiguous balance or movement aborts the transaction. Repeating on the same copy should return an empty map. Close that shell before running any other database tasks.

## Inventory work packages

### F1 · Foundations · 4–6 developer-weeks · 29 features

1. **Access and records (S1).** Replace implicit first-membership selection. Reject inactive accounts and stale sessions. Cover account, role, location, record, attachment, export and background job boundaries. Preserve the last active owner. Test direct storefront URLs and suspended suppliers. Specify recovery and audit events. Deliver COM-01 through COM-03 and C11.
2. **Database rehearsal (S1).** The [database configuration](../config/database.yml) and Gemfile currently use SQLite. Introduce PostgreSQL support in a separate change for development, isolated tests, CI and deployment. Account for primary, queue, cache and cable stores. Rehearse on a restored copy. Compare IDs, references, amounts, time zones and attachment keys. Keep the original system available for rollback.
3. **Catalog and ledger (S2, INV-01–03).** Replace global SKU uniqueness with an account-scoped variant key after checking collisions. Create one default variant for existing simple products. Store base units, exact conversion snapshots, batch, expiry, physical count, reservations and cost. Introduce signed opening entries from reconciled counts at a fixed cutoff. Retain earlier history separately to prevent double counting.
4. **One stock writer.** Route both inventory controllers and [fulfillment](../app/services/fulfillment_service.rb) through a transactional service. Authorize the actor, deduplicate the operation, lock balances in stable order, validate available stock, write movements and update projections together. Preserve reasons and actor identity. Implement paired transfers, counts, release, quarantine and expiry rules. Verify FEFO physical allocation and FIFO receipt costing separately.

**F1 exit** — two cartons of 24 become 48 base units. Receive 100 at A, transfer 20 to B, issue 5 from A and reconcile 75/20. A failed destination write leaves both locations unchanged. A count of 95 against 100 creates a signed −5 adjustment. Two concurrent claims for the last five units yield one reservation. Repeat these tests on PostgreSQL.

### F2 · Operations and pilot · 4–6 developer-weeks · 34 features

| Package | Implementation | Proof |
|---|---|---|
| S3 · INV-04–05, COM-07 | Post supplier purchases, receipts and returns. Record completed sales, costs, expenses, reversals and linked returns/exchanges. Keep reported external payment state independent of stock. | Duplicate receipt posts once. Excess return fails. Costs and corrections reconcile to the source transaction. |
| S4 · INV-07–08 | Replace mixed-merchant checkout with a single-shop customer or guest request. Reconcile listing display and agreed prices. Scope guest status access. Reserve on confirmation, reconfirm amended agreements, consume only at the approved dispatch or handover event. | Submit without reserving. Confirm five, hand over two, cancel three. Two leave stock, three are released, retry has no effect. Unpublishing blocks discovery and direct access while retaining inventory. |
| S5 · INV-06, INV-09, C19, COM-05–06 | Use the same sale service for barcode POS. Add receipts, import preview and validation, scoped exports, moderation reasons, in-app alerts and filtered reports. | Duplicate POS submission creates one sale. Invalid imports leave no unintended changes. Printed references match records. Net sales exclude pending requests and reverse returns. Gross profit uses posted cost snapshots. |

**Pilot cutover** — pause writes, take a final consistent snapshot, migrate reviewed records, verify constraints, per-location stock, reservations, financial control totals and attachments. Reopen one pilot site after G1–G9 review. Stop on unresolved access, duplicate posting or reconciliation failures. Before reopening, restore the matching build and snapshot if needed. After new writes, preserve and reconcile them before any rollback or forward repair.

## Legacy retirement and cleanup

The [current feature audit](feature_inventory.md) documents live behavior. A proposed exclusion does not authorize deleting an active workflow. Keep the current release operable during migration.

| Existing surface | Proposed MVP handling |
|---|---|
| Payment creation, webhooks, Stripe placeholder and checkout button (C25, I36) | Gate these together in the MVP build. Retain historical payments and events. Introduce reported unknown/unpaid/partial/paid status with source and correction history. Never infer new external status from old events. |
| Mixed carts, reviews, conversations, service bookings and email jobs (I48, I49, I51, I53, C21) | Inventory open commitments and queued work. Agree how to close or retain them. Disable corresponding entry points, deep links, submissions and job scheduling for the MVP. Keep required in-app alerts and single-shop requests. |
| Bulk product operations and analytics (C16, C24, I61) | Keep validated CSV import/export and required operational reports. Separate bulk edits and advanced analysis. Verify that hidden actions cannot mutate data. |
| Dormant purchase orders and forecasts (I23, I20) | Keep migrations and history. Distinguish excluded purchase-order management from required supplier receipts. Review foreign keys and reports before any schema retirement. |

For each retirement, first prove the replacement or retention path, test the disabled state and preserve recovery options. Remove source files only after confirming no active consumers. Keep the legacy regression suite distinct from MVP exclusion checks. The current payment-provider release checklist applies to the current app until that transition.

**Workspace housekeeping completed** — removed 13 ignored setup and test artifacts totaling 167,721,022 bytes. Retained the installed Ruby and libyaml build, active server logs, SQLite data, uploads, original ZIP, archived documents, migrations, CI and marketing scripts. No tracked script was identified as redundant.

## Subsequent phases

| Phase | Developer-weeks | Scope and exit check |
|---|---:|---|
| F3 · Extract proven common code | 1–2 | After Inventory acceptance, create independent Rails app boundaries for Inventory, Property and Patient. Reuse proven UI, test helpers and infrastructure only. Separate databases, users, secrets, storage and releases. Shared code must load without domain models. |
| F4 · Property core | 3–5 | 22 features. Register owners, properties, units, tenants and leases. Derive vacancy, preserve renewals, allocate charges and receipts, separate deposits. Test concurrent overlapping agreements, repeat billing and arrears reports. |
| F5 · Property extension | 3–5 | 12 features. Join long leases and short stays under one availability check. Add inspections, maintenance, expenses, reminders, public listings and restricted inquiry links. Verify one expense per repair and revocable unit-specific access. |
| F6 · Patient core | 5–7 | 32 features. Use synthetic data for clinic setup, patient identity, consent, scheduling, encounters, authorizations, amendments and audit. Require independent clinical and privacy review. Demonstrate denied access, identity mismatch handling and preserved note history. |
| F7 · Patient extension | 5–8 | 9 features. Stage manual billing, laboratory verification, dispensing and read-only released documents separately. Test reversals, wrong-patient rejection, restricted release, proxy revocation and atomic stock updates. Require specialist review before real use. |
| F8 · Restricted offline | 4–7 | C26. Begin with approved nonclinical drafts. Show pending state until server acknowledgment. Reauthorize, deduplicate and check versions on sync. Demonstrate conflict review, expiry and revocation. Keep final stock, money and clinical operations online. |
| F9 · Release validation | 3–5 | Rehearse restore and deployment per app, complete role-based walkthroughs including low bandwidth and small screens, verify worker monitoring and record independent pilot sign-offs. |

## Decisions and acceptance evidence

| Due | Decision owner and questions from document 01 |
|---|---|
| F0 | D01 currencies are US dollars (USD) and Kenyan shillings (KES). Country, local business dates and regional review remain open. D14 covers hosting, volumes, acceptable downtime and data loss, connectivity and pilot sites. D15 expense scope is reopened. P42 remains a proposed change to the original exclusion until confirmed. Any expense ledger must belong exclusively to its application. |
| F1–F2 | Engineering and merchant lead — D02 repository and PostgreSQL migration. D03 recovery. D04 costing, rounding and opening balances. D05 amendments remain open. D06 single-shop guest access, POS and external payment reporting. |
| F4–F5 | Property lead — D07 booking boundaries, proration, deposits and corrections. D08 public listings and restricted maintenance submissions. |
| F6–F7 | Clinic, privacy, lab and pharmacy reviewers — D09 access, consent, retention and identity. D10 result verification and escalation. D11 dispensing scope. D12 portal release and guardians. |
| F8 | Security and operations — D13 approved devices, stored data, expiry, conflict handling and offline boundaries. |

For each included CSV row, record commit, test reference, reviewer and verification date. Link the test reference to the migration, manual steps, expected and observed effects and any exception. For excluded rows retain the selection and record evidence that relevant interfaces are unreachable in the MVP build.

Release review covers **G1** build and scans, **G2** access, **G3** integrity and concurrency, **G4** migration, **G5** report reconciliation, **G6** browser experience, **G7** recovery and operations, **G8** domain approval, **G9** scope and **G10** offline behavior when applicable. Unresolved data loss, unauthorized access or patient safety findings block the affected pilot. Record which gates were executed against which commit.
