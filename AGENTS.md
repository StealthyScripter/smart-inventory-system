# Coding agent manual

This Rails repository serves public marketplace pages, customers, merchants, back-office staff and platform administrators. Read the [developer manual](docs/developer_guide.md) for setup and debugging, [user manual](docs/user_guide.md) for intended workflows and [audit](docs/feature_inventory.md) for known discrepancies.

## Before editing

1. Check `git status --short` and inspect relevant diffs. Preserve unrelated work. The project root contains `Gemfile`. Older references to an outer Docker Compose workspace are optional historical context.
2. Identify the actor, account, supplier, location, HTTP method, path, expected result and observed effect. Trace `config/routes.rb` → controller and inherited filters → service/model → ERB and shared partials → request spec. Search with `git grep` to exclude ignored runtime files.
3. Use the existing Ruby installation when available. In this Windows workspace run `$env:Path="$PWD\tmp\ruby\bin;$env:Path"` in each new PowerShell session. Check `bundle check`. Preserve `tmp/ruby` and local database files. Do not clean the whole temporary directory.
4. Confirm the test database is isolated before running tests. Use a dedicated shell, check for database overrides and set `$env:RAILS_ENV='test'` in PowerShell or `export RAILS_ENV=test` in a POSIX shell. Never put credentials, real customer information, database copies, logs or generated dependencies into a patch.

## Change checklist

| Area | Preserve and verify |
|---|---|
| Access | Platform roles, active account memberships and legacy supplier links are distinct. Scope record lookup to the actor. Check action permissions server-side. Exercise a permitted user, a lower privilege user and another account. Check persisted state after denied requests. |
| Discovery | Compare `SearchService`, `Product.publicly_listed`, listing status/visibility and product scope. Test signed-out detail, search and storefront. Keep cost, internal notes and private stock out of public views. |
| Inventory | Preserve product/location identity. Route changes through `StockPosting`. Test absolute counts, pack conversion, paired transfers, duplicate tokens and signed movement balances. Keep on-hand changes and movements atomic. Manual holds change reserved quantities only. Run `spec/requests/merchant_stock_entries_spec.rb` and `spec/requests/merchant_transfers_spec.rb` on both adapters and `spec/services/stock_reservation_concurrency_spec.rb` on isolated PostgreSQL. Check reorder warnings against available units. |
| Commerce | Use `CheckoutService`, `PaymentService`, `PaymentWebhookService` and `FulfillmentService`. Test order item ownership, price snapshots, duplicate callbacks, invalid transitions and rollback after failed shipment. Keep provider tests local. |
| Services | Check `ServiceBooking::TRANSITIONS`, both portals, ownership, quote, calendar and notifications. Verify terminal states. |
| UI | Follow existing ERB, shared components, importmap and Turbo conventions. Verify form nesting, errors, empty states, keyboard use, small screens and role-specific navigation for changed views. |
| Persistence | Add a migration for schema changes. Inspect the generated schema diff. Preserve legacy ownership and existing records. Test changes on a disposable copy. Avoid reseeding as a debugging shortcut. |

## Verify and report

- For bugs add a focused reproducer. Confirm its failure, implement the smallest coherent fix and rerun it. Use request specs for access and workflows, model specs for constraints and service specs for transactions. For example, run `bundle exec rspec spec/requests/inventory_spec.rb`.
- Run related specs and `bundle exec rspec`. Check `ruby bin/rails zeitwerk:check` for loading changes. See [.github/workflows/ci.yml](.github/workflows/ci.yml) for lint, security and importmap checks. For UI changes use the [walkthroughs](docs/manual_test_scripts.md). Distinguish browser observations from request tests.
- Update the matching manual when changing routes, permissions, setup, labels or transitions. For documentation edits check links and commands against source. Run `git diff --check` and review untracked files too.
- Summarize changed behavior, files, commands, actual results, skipped checks and remaining risks. Flag a newly observed defect separately when fixing it would exceed the request.


## Smart Patient domain

Keep clinical changes within patient models, `PatientPortal`, `PatientMeasurements` and `PatientSummary`. Use explicit active ClinicMembership roles for staff access; Inventory AccountMembership or platform roles never grant new clinical permissions. PatientAccess links patients independently without staff memberships. Preserve grandfathered clinical grants recorded by the migration. Scope all patient/profile/observation/export and correction lookups to the active organization. Preserve the separate patient landing/login paths and patient deployment configuration.

Observations and consultations are historical records: never replace or delete saved values. Corrections append a linked observation, require a reason, preserve staff/source/time and cannot branch from an already superseded row. Use the measurement catalog's standardized units; do not add diagnoses, recommendations or risk scores. Missing calculations remain unavailable. Blood pressure formulas require timestamp-matched components. Demographic and appointment changes must preserve audit history and optimistic locking.

Run `spec/models/patient_tracking_spec.rb`, `spec/requests/patient_tracking_spec.rb` and `spec/requests/basic_suite_spec.rb` plus the full suite. Follow the Smart Patient section of [manual walkthroughs](docs/manual_test_scripts.md) and update [the completion register](docs/patient_mvp_register.md). Use fictional data and a dedicated test database; never commit patient exports or database files.

## Sequential suite restoration gates

The latest user clarification requires application-specific workstreams in order: Inventory, then Patient, then Property. Complete tests, browser checks, persistence, documentation and a completion register for each; **pause for explicit approval before the next application**. Inventory remains a public marketplace with customer/employee/manager/owner workspaces. Patient's future explicit clinical roles are patient, physician, receptionist and authorized triage, plus separately authorized practice administration. Property must have only Property Manager and Tenant operational experiences. Never infer a role grant across applications.

Inventory preservation evidence and checks live in [its completion register](docs/inventory_completion_register.md). Restore historical behavior through the existing services, not a Git reset. Checkout remains a pending request; stock deduction remains at merchant confirmation. Procurement receipts use StockPosting, retain original price/receipt history, and must be atomic/idempotent. Test legacy unowned records as well as selected organizations. Historical forecast display is read-only; do not turn an old placeholder into a new predictive engine. Protect business report exports server-side, not only in navigation.

Clinical history now has database triggers as well as model immutability. Preserve `ClinicHistoryProtection` when migrations rebuild SQLite tables; generated Ruby schemas explicitly reinstall it. Original/normalized units are separate; see [measurement conventions](docs/patient_measurements.md). Patient-reported entries require the exact active identity, review before arithmetic, and explicit clinical release before clinical records reach the portal. Test both adapters and retain full CSV access when charts sample histories.

Patient completion adds versioned plans/goals/tasks and medication records (`ClinicalVersioned`), explicit version-bound releases, patient feedback, and manual invoices/ledger (`ClinicBilling`). Change reasons and immutable snapshots are required. Goal/task changes advance the parent plan version. Never bypass invoice row locks or mutate finalized line/ledger history. Supported two-decimal currencies include the suite's existing KES. Administrative metrics are descriptive and must label periods, denominators and missing inputs. New clinical practice signup creates no generic account membership. Existing-identity invitation activation requires its current password; a clinic invitation must never reset another application's shared credentials.

Shared importmaps require the configured CSP nonce; do not replace it with `unsafe-inline`. Patient Chrome forms require `same-origin` rather than `no-referrer` policy. Run full adapter regressions after shared security dependency changes. The arbitrary-SQLite-path guard in `LocationSplitRehearsal` is intentional: run a fresh default test database inside a clean source directory, never weaken that guard for convenience. Current Patient gate evidence is [the completion register](docs/patient_completion_register.md); Property remains approval-gated.

## Smart Property domain

Only Property Manager (`PropertyMembership`) and Tenant (`TenantAccess`) are operational roles. User approval for this workstream was granted after `711b368`. Do not infer Property access from Inventory, clinical or platform roles. Legacy manager grants are backfilled only for accounts with existing property records; an explicit operator bootstrap is available for known empty legacy Property installations. New registrations create no generic account membership.

Use `PropertyPortal`, scoped record lookups and server-bound actor/account/tenant/source fields. Keep main navigation to the seven authorized basic areas. Tenant projections and `PropertyVisibility` must protect other tenancy records, internal notes/messages and unreleased conditions/leases. Property documents use authenticated `/property/documents/:id`; preserve public blob/proxy/representation/disk denial for PropertyDocument files while keeping Inventory images public. All file forms require multipart encoding. Never accept arbitrary signed attachment IDs in place of new uploads.

Keep leases/renewals/documents and condition/photos historical. `PropertyHistoryProtection` must survive migrations and Ruby schema loading. Do not mutate a saved condition: append a linked follow-up. `PropertyPayments` locks manual receipt allocation, rejects overpayments, reconciles cumulative/history totals and supports exact retry tokens. Retain original RentEntry totals/identities and explicitly unknown legacy dates/staff; corrections need reasons and immutable signed history. No payment collection, automatic late fees, liability/deduction decisions or enterprise accounting is authorized. Use full adapter suites, `property_*` request specs, PostgreSQL receipt concurrency, actual browser uploads/private downloads and restart checks. See [the Property register](docs/property_completion_register.md).

## Essential merchant business workflows

Keep `Supplier` storefront identity distinct from explicit `owner_account_id` private procurement contacts; do not change a product's catalog supplier to associate a vendor. Independent `MerchantCustomer` records may link an existing order identity without editing its platform account. `StoreSalePosting` groups immutable `SalesTransaction` lines and invokes `StockPosting` atomically; dashboard/directory totals count headers plus legacy ungrouped sales only. Preserve submission fingerprints, business/product locks and snapshots. Expenses require attributed immutable revisions and correction reasons; procurement must not auto-create a second expense. `PurchaseOrderReceiving` supports locked partial receipts, outstanding limits and agreed-cost snapshots through existing stock posting. Preserve unknown legacy ownership under existing back-office permissions. `MerchantHistoryProtection` guards must survive future table rebuilds and schema loading. Run new merchant contact/POS/expense/partial-procurement specs, PostgreSQL business concurrency and full adapter regressions; see `docs/business_workflows_register.md`.
