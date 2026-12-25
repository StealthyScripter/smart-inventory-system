# Suite restoration plan

Starting commit: e51d8af. Working tree clean. Rails 8.1.1, Ruby 3.4.4, importmap/Turbo/ERB, SQLite default and PostgreSQL support. No production release SHA is recorded locally; deployment configuration is a template. No live production changes are authorized or attempted.

1. Audit history and reproduce tests; produce regression inventory.
2. Restore Inventory marketplace root, role-aware sign-in/navigation and public storefront protection. Reconnect historically removed purchase orders using current StockPosting rules, preserve checkout snapshots and fulfillment deduction semantics.
3. Repair fresh migration ordering as an Inventory prerequisite; verify upgrades without changing existing data. Patient-specific integrity/units/charts wait for the Patient gate.
4. Add explicit clinical roles and independent patient identity access, reception/check-in/intake/physician workflow and safe release controls.
5. Add clinical catalog, documented calculations, treatment goals/tasks, medication history, manual billing ledger and database-derived administrative reports; inspect authorized prototype before visual changes.
6. Extend Property with small dedicated screens, leases/documents, maintenance, manual payments and historical conditions/attachments.
7. Verify both adapters, full migration/upgrade paths, role-based browser workflows and restarts; record actual outcomes, commit and push milestones.

No speculative forecasting, external clinical/payment integrations, new frontend framework or shared generic dashboard.

## Initial regression inventory

| Application | Feature | Previous functionality | Current functionality | Classification / action |
|---|---|---|---|---|
| Inventory | Public default | `62a51b4` root `home#index`; refined marketplace `c32eea6`/`47d4b36` | `21dcac0` makes APP_PRODUCT inventory show basic suite landing | Regressed; restore marketplace root |
| Inventory | Product/category/search/sort/images | Marketplace foundation `4537b99`, subsequent listing separation | Controllers, ERB and tests retained | Preserved; verify through restored entry point |
| Inventory | Merchant storefronts | Public storefronts with goods/services | Direct `Supplier.find` exposes unpublished merchant metadata | Partially implemented; scope public discovery without hiding separately public listings |
| Inventory | Customer sign-in/workspace | Dedicated customer routes and navigation | Inventory-context sign-in always chooses merchant path; merchant membership overrides shopping navigation | Regressed; explicit shopping/operations workspace |
| Inventory | Stock counts/transfers/reservations/movements | Sophisticated StockPosting and fulfillment milestones through `62a51b4` | Retained services, guarded routes and specs | Preserved; rerun both adapters and concurrency coverage |
| Inventory | Customer order lifecycle | Persistent authenticated cart, snapshots, merchant confirmation deducts stock, cancellation reversals | Retained; checkout does not check quantity against currently available stock | Partially implemented; validate availability without changing deduction timing |
| Inventory | Anonymous cart | Historical `cart_and_checkout_spec.rb` requires customer login | Still authenticated | Preserved; guest cart was not previously supported, do not invent it |
| Inventory | Purchase orders | `5986174`/`e6a078c` supplier purchase creation and receiving | Controller/views/routes deleted in `772d292`; models retained | Regressed; safely reconnect scoped procurement |
| Inventory | Historical forecasting | Old stub deleted in `772d292` | No live workflow or validated implementation | Outside authorized restoration scope for predictive additions; preserve evidence |
| Patient | Core MVP at `e51d8af` | Registration, profiles, appointments, immutable consultations/observations, charts/exports/calculations | Present; 100-row chart truncation, fixed units, generic staff roles | Preserved core / partial remaining scope; extend without replacement |
| Patient | Migration chain | Legacy users/location circular dependency | PostgreSQL fresh migration fails before creating users | Regressed foundation; safe deferred FK correction |
| Patient | Remaining seven modules and clinical role workflows | Approved in current instruction | Not yet present beyond core measurements | Missing; implement in milestones 4–5 |
| Patient | Prototype reference | Approved protected Site, version 2 | Authorized Sites connection can identify source and screenshot | Working but unverified; inspect source/rendered reference |
| Property | Basic properties/tenants/rent | Ten-module baseline CRUD and monthly cumulative rent | Present, organization scoped | Preserved; extend lean domain screens |
| Property | Leases/maintenance/manual receipts/condition | Authorized current specification | Not present | Missing; implement lightweight records and protected attachments |
| Suite | Shared identity/organization/audit | Existing User, AccountMembership, Account, AuditLog | Present; distinct platform and membership roles | Preserved; keep application policies separate |

Baseline reproduced: SQLite 428 examples and PostgreSQL 429 examples, zero failures. Fresh PostgreSQL migration failure reproduced at the users/location dependency. Approved Patient Site version 2 source at e201a81d was obtained read-only through authorized Sites access; no prototype publication changes.


## Sequential clarification and current gate

Only Smart Inventory is active. Its [completion register](inventory_completion_register.md) records restoration, verification and limitations. Patient feature development has not begun; authorized prototype source inspection was read-only. Stop for user approval after Inventory. Stop again after Patient before Property; Property has only Property Manager and Tenant operational roles. Shared infrastructure does not imply cross-application business permissions.


Inventory implementation `2835e2d` is independently verified: 447 SQLite examples, 449 PostgreSQL examples, complete fresh migrations and baseline upgrades on both adapters, five primary-role browser walkthroughs at 390/768/1440px, real restart persistence, and clean-source SQLite/schema/loading checks. The [Inventory gate](inventory_completion_register.md) records security limits and the supported isolated-product deployment topology. **Inventory approval was granted; Patient development proceeded as the second workstream. See the current Patient gate below.**

## Patient workstream gate — 25 December 2026 UTC

Patient completion began at `39169eb` after explicit approval. [Its completion register](patient_completion_register.md) records the seven completed modules, distinct clinical/portal roles, foundation/security fixes, full adapter suites, fresh/upgrade/schema verification, browser matrix and restart evidence. Inventory marketplace/merchant architecture remains preserved; shared dependency/CSP changes were followed by full suite and Inventory/Property browser regressions. Property was subsequently explicitly approved and completed as Workstream 3. Its current Manager/Tenant, lease, maintenance, payment and condition scope is recorded in the Property completion register and consolidated suite register.

## Final suite gate

All sequential workstreams have been delivered: Inventory restoration, Patient completion, then approved lightweight Property implementation. See [the consolidated completion register](suite_completion_register.md) for final committed-source, migration/upgrade/schema, browser/persistence/security and limitation evidence. The initial regression inventory above remains the original audit snapshot, not a description of the restored current applications.
