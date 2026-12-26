# Smart Inventory restoration — completion gate

Starting revision: `e51d8af`. Audit milestone: `f173fac`. Fresh migration prerequisite: `ffbd935`. Ending implementation revision: `2835e2d`. The subsequent verification-only documentation commit is identified in the final delivery message. No deployed production SHA is available in this checkout; all browser/database evidence below is local, using fictional data. No deployment was performed.

## Preservation and restoration inventory

| Feature | Historical evidence / previous behavior | Final behavior | Classification |
|---|---|---|---|
| Default public marketplace | `62a51b4` and marketplace redesigns; `21dcac0` substituted a suite landing | `APP_PRODUCT=inventory` opens the existing customer marketplace without sign-in | Regressed → restored |
| Public product/category/search/sort/image interfaces | `4537b99`, `c32eea6`, `47d4b36`; existing listing separation | Existing interfaces and identity retained; public navigation is available beyond the home page | Preserved and verified |
| Storefronts and public privacy | Public goods/services; unrestricted supplier lookup exposed draft metadata | Searchable storefront; private empty/paused/discarded/inactive merchants withheld; separately published goods from a draft shop expose a minimal catalog and published ratings, not unpublished branding/contact/address | Partially implemented → corrected |
| Customer authentication and registration | Customer paths; Inventory context routed all users to merchant | Customer sign-in stays shopping; registration stays customer registration; explicit authorized workspace switching | Regressed → restored |
| Cart and orders | Authenticated, single-shop persistent cart; pending order before merchant confirmation | Quantity validation; known-stock shortage checks; historical price snapshots; direct order confirmation and existing order/status history | Preserved and strengthened |
| Confirmation, shipping and cancellation | Existing FulfillmentService/StockPosting confirmation deduction and cancellation reversals | No change to accounting timing; competing confirmations cannot make stock negative; shipment/cancellation tests retained | Preserved and verified |
| Employee workspace | Membership permission map and assigned-location platform roles | Dedicated daily operations, assigned-location information, authorized stock/order lookup; no automatic receiving/fulfillment/team/report permission | Restored distinct experience |
| Manager workspace | Operational dashboard, catalog, stock, orders and reports | Existing operational tools retained; team/role management remains denied to managers | Preserved and verified |
| Owner workspace | Merchant business overview, organization/store/team/settings/reporting | Existing ownership tools retained; selected-account isolation and explicit workspace switching | Preserved and verified |
| Stock posting/counts/transfers/reservations/conversions/history | Milestones through `62a51b4` | Existing engines retained and covered on both adapters, including reservation and competing-order concurrency on PostgreSQL | Preserved and verified |
| Procurement | `5986174`/`e6a078c`; removed in `772d292` | Scoped purchase creation, price snapshots, order/cancel transitions, explicit destination receiving, atomic receipts, retry protection and audit; legacy `/purchase_orders` retained | Regressed → restored safely |
| Manual/legacy sales history | Sales screens removed in `772d292`; modern manual selling retained at `/merchant/sales` | Authorized manual selling remains; `/sales` and printable `/sales/:id` restore scoped historical records | Regressed → restored |
| Stored demand forecast history | Historical screen showed stored estimates plus an unimplemented ML placeholder | `/forecasting` restores authorized date-filtered, paginated stored estimates; absent values stay unavailable | Regressed → restored read-only |
| New forecast generation / new variants / guest cart / fulfillment-option engine | No working approved engine or variant model in the audited implementation; cart explicitly required login | No speculative engine, new product-variant system, anonymous cart or new delivery-option subsystem introduced | Outside authorized new capability scope |
| Customer basic account details | Profile hub existed; settings linked back to itself | Name/contact edit with audit; email changes require current password; submitted role/identity IDs ignored | Missing → implemented |
| Merchant analytics permission | Any merchant membership could request business report/CSV | `manage_orders` permission required on both report and export | Authorization defect resolved |
| Role-labelled navigation and responsive shell | Enterprise employees labelled Business admin; header could overlap at smaller widths | Actual membership label, permission-relevant navigation, readable header and wrapping tool actions | Corrected and visually verified |

## Actual verification

| Check | Result |
|---|---|
| Initial SQLite / PostgreSQL baselines | 428 / 429 examples, zero failures |
| Final SQLite suite | **447 examples, 0 failures** |
| Final PostgreSQL suite | **449 examples, 0 failures**, including both concurrency examples |
| Competing stock operations | Both isolated PostgreSQL concurrency examples passed: reservation and merchant order confirmation |
| Full fresh migration chains | Passed from empty SQLite and PostgreSQL databases; no schema-load workaround |
| Baseline upgrades on both adapters | Passed; stock/reservations, order prices, purchase data, Patient clinical history and Property/rent relationships preserved |
| Schema-loading workflow | Passed when loading committed baseline schema for each upgrade rehearsal |
| Browser functional workflow | Passed: public search/category/price sorting/storefront/media/detail; customer cart edit/remove/order/account edit; employee read-only restrictions; manager confirmation/packing/shipping; owner procurement/receiving |
| Browser responsive checks | All five experiences exercised at 390px, 768px and 1440px; screenshots inspected; final header/history/printing and expected backend 404/403 checks passed; no JavaScript runtime exceptions |
| Persistence after restart | Passed in browser after a real server restart; customer account edit, order price/shipping/tracking, procurement receipt, sales history and stock retained; signed stock ledger reconciled |
| Rails eager loading | Passed |
| RuboCop / Brakeman / importmap audit | 323 Ruby files, no offenses; default Brakeman 0 errors/0 warnings (1 existing ignored); all-checks Brakeman has 2 unchanged baseline findings for environment-variable-name constants; importmap: no vulnerable packages |
| Documentation / diff checks | Passed; final staged check and clean-source result recorded below |
| Clean committed-source regression | `2835e2d` archive loaded a fresh SQLite schema, passed **447 examples, 0 failures**, and passed eager loading; no untracked source dependency |

Request coverage includes forged role fields, password-protected email changes, foreign purchase suppliers/products/locations, immutable final receipts, rollback on one failing receipt line, duplicate receipt retries, employee write/report denial, manager team denial, authorized owner access and Inventory-deployment rejection of Patient/Property private routes. Existing customer-order ownership and merchant-account isolation tests remain intact.

## Shared impact and limits

- Shared session/authentication, organization selection, existing platform roles, active memberships and host-only product session cookies are reused. No Patient or Property business feature was developed in this workstream. Their existing regressions run in the full suites; both applications' existing fictional records survived upgrade rehearsals.
- Supported verified local/deployment topology is the existing product launcher with `APP_PRODUCT` and a separate database/storage/session cookie per application. The maintenance/mixed mode with no `APP_PRODUCT` retains legacy access behavior; shared-database clinical/property permission redesign belongs to their explicitly gated workstreams. Do not treat an Inventory role as a new clinical or tenancy grant.
- Checkout does not reserve or deduct stock. It creates pending requests; merchant confirmation still rechecks/allocates stock atomically. Products with tracked stock must have sufficient available units; explicit preorders and legacy listings with no stock rows remain requests, clearly labelled. Concurrent pending requests are not guaranteed allocations.
- The owner/manager dashboard's order-value metric includes all order statuses and is labelled accordingly; it is not collected revenue. Existing manual payment support is unchanged; no real payment integration was added.
- Historical destructive sale deletion and direct stock increments are not reinstated. Procurement receipts use StockPosting and retain history. Finalized purchases/lines cannot be silently replaced or deleted. Historical receipt timestamps/locations that were never recorded remain unknown.
- The old forecast UI contained an ML placeholder, not a working generation engine. Only stored historical estimates are restored; no model, confidence fabrication or predictive integration was added.
- A separate Gem advisory-database audit was not run because `bundler-audit` is not installed; no runtime dependencies changed. All-checks Brakeman reports the same two medium findings as `e51d8af`: `SECRET_KEY_ENV` and `WEBHOOK_SECRET_ENV` in the unchanged Stripe stub contain environment-variable names, not credential values. No finding was suppressed or test weakened. Remote CI results have not been inspected.
- Live production version, live provider behavior and deployment are unverified. No production data was accessed, reseeded or reset.

## Delivery history and approval gate

1. `f173fac` — historical audit and both baseline suites.
2. `ffbd935` — backward-compatible fresh migration dependency and fresh-chain CI checks.
3. `2835e2d` — public marketplace, role workspaces, scoped procurement, historical reads, regression tests and documentation; pushed to `origin/main`.
4. Verification-only completion register — clean-source run passed; final delivery commit records this gate. Working tree checked clean after delivery.

**Stop after this Inventory gate. Patient completion requires explicit user approval. Property follows a separate approved Patient gate and must have only Property Manager and Tenant operational roles.**


## Verification command record

Commands ran with Ruby 3.4.4. Database overrides were inspected first; every migration/upgrade command targeted a dedicated fictional/disposable database, never a live application database.

```sh
RAILS_ENV=test bundle exec rspec
RAILS_ENV=test DATABASE_URL=postgresql:///suite_inventory_release_20261224_test bundle exec rspec
RAILS_ENV=test ruby bin/rails zeitwerk:check
bundle exec rubocop --cache false
bundle exec brakeman -q --no-pager
bundle exec brakeman -A -q --no-pager
bundle exec ruby bin/importmap audit
git diff --check
```

Fresh-chain rehearsals ran `bundle exec rails db:migrate` on `/tmp/suite-inventory-fresh.sqlite3` and `suite_inventory_fresh_20261224_test` with test environment and schema dumps redirected to `/tmp`. Upgrade rehearsals loaded `e51d8af`'s committed schema into `/tmp/inventory-upgrade.sqlite3` and `suite_inventory_upgrade_20261224_test`, inserted only fictional cross-application fixtures, migrated, and verified preservation. The final release PostgreSQL database also completed a full fresh migration chain before its 449-example suite. Schema-loading and clean committed-source checks used new empty temporary SQLite databases. No existing application database was dropped, reloaded or reseeded.

Browser evidence is separate from request specs: local Chrome exercised the documented workflows with all five primary roles, all three viewport sizes, inspected screenshots, explicit 403/404 checks, historical printing and no JavaScript runtime exceptions. A real server stop/start using the same database verified persistence, and opening balance plus signed movements reconciled to stock on hand. Additional historical platform/specialist roles retain existing request coverage; not every specialist membership combination received a separate browser walkthrough.

## Subsequent authorized merchant UI reorganization

Owner/Manager navigation and presentation now follow the approved merchant prototype with the user's final sidebar/tab/table modifications. Existing operational sophistication, mutation services, public/customer interfaces and historical records remain preserved. See [the merchant UI register](merchant_ui_register.md) for metric definitions, supported route mappings, explicit unsupported prototype elements and actual verification. This is a separate presentation-only authorization after the MVP feature freeze; it does not reopen the backlog.

## Subsequent authorized essential business workflows

The explicitly authorized extension from `d1747e6` is complete: supplier/customer contacts (`8435122`), atomic multi-product POS (`2e77204`), expense ledger (`69c3700`) and partial procurement receipts (`b75abf7`). The approved merchant navigation and visual shell remain. Original unrelated backlog features, Help/Contact us and production deployment remain excluded. See [the business workflow register](business_workflows_register.md) for precise behavior, preservation boundaries and final evidence; `docs/mvp_traceability.csv` has four separately authorized entries rather than reopening historical backlog rows.

Final verification: **527 SQLite / 533 PostgreSQL examples, zero failures**, including all suite regressions and two new independent-connection business concurrency cases. Both adapters passed fresh full migration chains, current-schema loads with merchant history guards, and upgrades from `d1747e6` retaining fictional stock, supplier, Patient and Property records. Chrome completed supplier/customer creation/updates, two-line partial/final receiving, collapsed SKU search, quantity changes/removal, a single grouped receipt, expense correction/history and Manager access. Twenty-one changed-page viewport cases passed at 390/768/1440px; representative screenshots were inspected. A real merchant-preview restart retained exact values across 13 domain tables and authenticated retrieval. These checks do not claim exhaustive accessibility or production operation certification.

The user's initial schema column-order patch remains uncommitted and was reapplied exactly over the additive committed schema. No Patient/Property domain implementation or public/customer templates were modified. A restrictive receipt-quantity parameter whitelist and SQL-level immutability assertions were added during final verification. No new dependency or online payment mechanism was introduced.
