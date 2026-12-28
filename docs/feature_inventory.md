# Feature and documentation audit

Reviewed against application revision `c83cbec`. Evidence includes [routes](../config/routes.rb), controller filters, ERB forms, models, services, [seeds](../db/seeds.rb) and [request specs](../spec/requests). The local baseline passed 337 RSpec examples and Rails eager loading. Local HTTP checks confirmed sign-in redirects and 29 page responses across the buyer, enterprise owner and platform admin sessions. Browser coverage and live integrations require separate checks.

## Which documents to use

| Earlier gap | Current reference |
|---|---|
| README restricted scope to inventory. The previous feature list described notifications as absent. | [README](../README.md) and this inventory cover both inventory and marketplace work. |
| Demo logins and QA scripts assumed prior knowledge. No dedicated end-user manual was present. | [User manual](user_guide.md) explains tasks, roles, expected results and recovery. [Walkthroughs](manual_test_scripts.md) distinguish UI steps from backend tests. |
| Developer instructions depended on an external Compose workspace and left out local Windows setup, transaction boundaries and debugging. | [Developer manual](developer_guide.md) covers boot, persistence, failure paths and maintenance. |
| No repository-level coding agent manual was present. | [AGENTS.md](../AGENTS.md) describes safe changes, test selection and handoff. |

Use these references for current work. The [documentation archive](archive/) contains older milestone reports, numbered feature proposals, readiness audits and inventory-era notes. A database table, route or model method alone does not establish a working screen.

## Current capabilities and boundaries

| Area | Accessible today | Boundary or maintenance concern |
|---|---|---|
| Discovery | Home, catalog, search, service detail, supplier storefronts, tags and recommendations | Product and listing visibility are separate. `MerchantsController#show` finds a supplier by ID without requiring public shop status. Check direct URLs as well as search. |
| Identity | Guest signup, dedicated buyer and merchant registration, individual and enterprise membership, staff role editing | Default signup creates a guest. Merchants can switch between eligible shops at `/merchant/accounts`. Customer membership still uses the first active match. No password recovery route. |
| Merchandising | Inventory-backed products, listing editor, images, bulk status/scope, duplicate, CSV, service offerings and shop profiles | Bulk changes bypass callbacks. Imports commit row by row. Product update and listing synchronization can fail separately. |
| Inventory | Dashboard reorder warnings, site balances, physical count sheets, receipts and issues by pack or unit, manual and timed holds, adjustments, transfers, movement history, barcode and QR views, suppliers and locations | Counts cover assigned balances and require a recount after changes. Transfers require two sites owned by the selected shop and stock adjustment permission. Timed releases require a worker. Pack sizes can be entered directly or saved with effective dates. |
| Customer orders | Persistent cart, pending checkout, order history, tracking, receipt PDF and delivered-item reviews | Each cart accepts one shop. Checkout snapshots the current listing price, falling back to the product selling price. No customer order refund, return or cancellation screen. |
| Payments | Pending manual payment and signed test callback processing | Stripe adapter creates a local pending reference. Live checkout and settlement are unfinished. Starting payment does not prove payment. |
| Fulfillment | Whole-order stock deduction at merchant confirmation, partial shipments, cancellation reversals, tracking and customer notices | No checkout reservation or payment precondition. Legacy lines already processing or packed deduct on full shipment. Cancellation preserves the original order amount. |
| Services | Requests, scheduling, cancellation, completion, calendar and estimate PDF | Completed-service review validation exists, but the current review controller and form target product order items. |
| Communication | Existing conversation replies and read state, in-app notifications, queued email | Conversation creation action expects an existing conversation ID. No general compose-new workflow was found. Email delivery depends on workers and mail configuration. |
| Governance | Report endpoint, admin report status, hide/suspend controls and moderation records | Report creation has no general form in the reviewed views. Approve, restore and soft-delete controller branches exceed the visible moderation buttons. Verify target state independently from report disposition. |
| Analytics | Customer and merchant summaries with CSV, platform analytics for admins and regional managers | Customer totals include pending orders. Platform analytics action renders HTML. These summaries do not reconcile payments. |
| Proposed or legacy areas | Historical documents and schema references | RFQ and auctions remain proposals. Inventory restoration reconnects scoped purchase orders/receiving, historical sales and read-only saved forecasts; stock counts/transfers remain on StockPosting. See the Inventory completion register for verified current routes. |

## Maintain this audit

When changing a capability, check both its route and reachable form, action guards, affected database records and regression spec. Update the applicable user steps, developer explanation and walkthrough together. Record verification limits separately from product limitations.


## Smart Patient initial MVP — 24 December 2026

The [patient completion register](patient_mvp_register.md) records the patient-specific release beyond the earlier ten-module baseline: clinic dashboard and sidebar, searchable patient profiles with stable identifiers and duplicate checks, appointments, authored encounters, historical vital/laboratory/lifestyle observations, correction chains, date/type filters, simple trends, comparisons, CSV exports and labelled arithmetic calculations. Active organization owner/admin/manager memberships are required; patient lookups and exports are organization scoped. Demographic and appointment edits retain audit records.

Verification passed 428 SQLite examples, 429 PostgreSQL examples, Rails eager loading, full lint and security checks. Local browser checks used fictional records at mobile and desktop widths and confirmed persistence across server restart. A clean committed-source checkout passed all 428 SQLite examples. Prototype visual comparison and the unattached master prompt's additional lab list remain unverified. The register separately documents the pre-existing PostgreSQL migration-order defect and the successful baseline-schema/new-migration verification path. Advanced clinical features remain deferred.


## Smart Inventory restoration gate

The [Inventory completion register](inventory_completion_register.md) records historical evidence, restored entry points, procurement/sales/forecast history, role experiences, access corrections, database and browser checks, and remaining limits. The users/location migration-order defect documented above is now corrected by `ffbd935`; complete fresh chains and baseline upgrades passed on SQLite and PostgreSQL. Existing Patient and Property data/workflows remain covered by the full suites. Their expanded features are not implemented in this workstream and require separate approval gates.

## Smart Patient completion gate — supersedes the MVP limitations

| Capability | Current implementation | Verification / limitation |
|---|---|---|
| Explicit roles | Physician, Receptionist, authorized Triage, Administrator/Billing; independent PatientAccess portal | Inventory/platform ownership alone grants no new clinical role; new clinic signup grants no generic account membership |
| Catalog and history | Complete requested typed catalog; original/normalized units/source metadata, SQL-protected historical corrections, review/release, filtered sampled trends and full CSV | Documented physical/analyte conversions only; no universal reference ranges or diagnoses |
| Care plans | Versioned plans, qualitative/quantitative goals, tasks/reviews, progress and patient feedback | Parent release invalidated by goal/task changes; progress does not establish treatment causation |
| Medications | Clinician documentation, reconciliation/history/release, supply windows and separate reported adherence periods | Supply is not evidence of consumption; no autonomous prescribing or interaction service |
| Manual billing | Service snapshots, invoice arithmetic, locked immutable payments/refunds/adjustments/reversals, statements/printing/CSV | Currency totals separate; no collection or payment gateway |
| Reporting | Actual patient/appointment/workflow/financial metrics, filters, charts/distributions/aging, denominators/CSV/print | Availability-based utilization and recognized revenue unavailable without required records/policy |
| Patient portal | Activation/recovery/revocation, own appointments/requests, released measurements/charts/plans/medications, reported observations/feedback and own statements | No staff membership required; no internal/unreleased clinical/financial notes |
| Prototype | Read-only authorized version-2 source and rendered screenshots inspected; navy/teal Rails shell, cards, tables, responsive navigation | Functional scope retained; no pixel-perfect or production validation claim |

The [current completion register](patient_completion_register.md) records exact tests, migrations, browser roles/viewports, persistence/security checks and operator limitations. Earlier MVP role/chart/prototype constraints above are historical, not the current application behavior. Property was later approved and completed; see its register below.

## Smart Property completion — supersedes the ten-module baseline

Smart Property now has only Property Manager and Tenant operational experiences, explicit organization/tenancy grants, essential property/tenant metadata, multi-tenant leases and protected documents, maintenance/status/messages/photos, manual rent/deposit receipts/corrections and balances, and immutable released condition/damage history. Existing cumulative rent records and public Inventory images are preserved. Tenant backend projections and downloads exclude other tenancy/internal records. No collection gateway, enterprise analytics, liability decision, automatic late fees or legal document generation was introduced. See [Property verification](property_completion_register.md) and [the consolidated register](suite_completion_register.md).

## Final frozen-pilot interface acceptance — 27 December 2026

The [suite acceptance register](acceptance_review_register.md) records the complete implemented-page/role catalog, 224/224 page renders and 959/959 authorized desktop role cases, named browser workflows, full adapter regressions, compact clinical corrections, local production-image recovery/isolation evidence and explicit unverified interaction/security/VPS gates. Generated screenshots and the interactive gallery remain outside Git. Earlier verification counts in this audit are historical.
