# Approved Inventory implementation register

Starting source: `4deb1ab881854441229316b1f49bbaee0098a556`.
Approved reference: `cf0a8daf9a2a1b70bea9ccecba0f7a36cb5ada99`.
Exact source retrieved through the connected Sites account; hosted anonymous access returns 401.
Reference screenshots: ignored `tmp/inventory-implementation/prototype/manifest.json`.
Implementation is available for local review. Functional checks and limitations are
recorded below; final visual acceptance is pending.

| Approved screen | Existing route / implementation | Initial gap |
| --- | --- | --- |
| Marketplace | `/catalog`, CatalogController, SearchService | Approved public presentation, combined price/availability filters |
| Categories | `/search?type=categories`, SearchController | Dedicated presentation |
| Stores / storefront | `/search?type=merchants`, `/merchants/:id` | Dedicated presentation, scoped pagination |
| Product | `/catalog/:id` | Presentation |
| Cart / checkout | `/cart`, `/checkout`, CheckoutService | Existing cart is single-merchant; do not replace grouping engine |
| Customer orders/details | `/customer/orders`, `/customer/orders/:id` | Presentation |
| Messages / notifications | customer/merchant conversations, `/notifications` | No general compose-new workflow; do not invent one |
| Customer profile | `/customer/profile` | Presentation |
| Recovery | No existing Inventory recovery workflow | Unavailable; do not reuse clinical/property password reset |
| Dashboard | `/merchant`, Merchant::DashboardController | Match reference, keep three existing metrics |
| POS / completed receipt | `/merchant/sales`, `/merchant/sales/:id`, StoreSalePosting/StockPosting | Dedicated cashier; validated tender and till persistence absent |
| Products | `/merchant/products`, ProductOperations | Presentation; existing duplication/publication/archive |
| Inventory | `/merchant/inventory`, StockPosting | Presentation; retain receive/adjust/transfer/history |
| Completed sales | `/merchant/sales?view=completed` | Payment details unknown for historical receipts |
| Store orders | `/merchant/purchase_orders`, PurchaseOrderReceiving | Presentation only, preserve receipts/stock |
| Customer orders | `/merchant/orders`, FulfillmentService | Presentation only |
| Expenses | `/merchant/expenses` | No implicit cash-drawer movement |
| Contacts | `/merchant/contacts?kind=suppliers` or `customers` | Presentation only, merchant-owned identities |
| Analytics | `/merchant/analytics` | Add authorized completed-sale/till summaries, preserve existing CSV |
| Team | `/merchant/members` | Explicit supported assignment options; no historical role rewrites |
| Locations/settings | `/locations`, `/merchant/account_settings/edit` | Preserve management gates |
| Profile/help | `/merchant/profile` | Presentation and simple Inventory help |

## Role baseline and compatibility

Persisted local role counts were inspected read-only, without exporting identities:
`tmp/inventory-implementation/persisted-role-baseline.json`. No local database contained
Stock Clerk, Procurement Officer or Sales Representative role strings. Account roles
actually defined are owner/admin/manager/catalog_manager/inventory_manager/order_manager/
service_manager/support_staff/employee/viewer. Platform roles are a separate system.
Existing specialist assignments will remain stored with their original limited grants;
the Employee presentation must not grant them all Employee capabilities. New ordinary
Inventory assignments will offer owner/manager/employee/cashier only. Ownership and
last-owner protections remain authoritative; managers do not gain team/role powers.

## Authorized additive work

Cashier/Employee POS permission, attributable immutable payment snapshots and register
sessions/counts are new. Existing catalog, stock, grouped sales, procurement, expense,
contact and fulfillment engines are reused. Missing historical tender data remains
unknown. Closed tills cannot be overwritten. No online payment processing.

## Boundaries

Property/Patient source, tests, settings, routes and deployment tooling must remain
unchanged. Shared file edits, if needed, must be restricted to Inventory behavior and
covered by full adapter regressions. Existing databases and attachments are preserved;
review/test data is isolated. No production deployment or automatic Git push.

## Implemented Inventory changes

The five ordinary experiences are Guest, Customer, Owner / Manager, Employee and
Cashier. Owner and Manager share the business layout; their original management
permissions remain distinct. Employee and Cashier sign in directly to POS. Cashier
has no business sidebar, directory, procurement, financial analytics, stock-write,
team or settings access. Direct requests and forged writes are denied server-side.
An independently authorized Customer identity can explicitly enter shopping without
turning its business membership into a customer permission grant.

Marketplace categories, stores, storefront tabs, product details, combined filters,
server pagination, customer account pages and the seven-section business navigation
use Inventory-only layouts and scoped CSS. Product publication, archival, duplication,
stock adjustments/transfers, procurement receipts, checkout, fulfillment, contact
ownership and expense corrections retain their existing services. The approved
multi-product POS delegates to StoreSalePosting and StockPosting inside one locked
payment transaction. SKU/barcode/name lookup exposes selling information only.

InventorySalesOverview counts completed receipt headers plus legacy standalone sales once, distinguishes delivered
marketplace orders from POS receipts, retains unknown historical tender methods,
and reports day/week/month in `INVENTORY_TIME_ZONE` (default `Africa/Nairobi`).
Expenses are not implicitly cash taken from a till. The existing marketplace CSV
export remains available and is labelled accordingly.

### Additive migration

`20261230150000_create_inventory_tills` adds three tables:
`inventory_till_sessions`, `inventory_sale_payments`, `inventory_till_counts`.
It adds one composite identity index to `store_sales`; existing table columns and
foreign keys are preserved. Composite foreign keys bind account, register and user.
Model protections and SQLite/PostgreSQL triggers prohibit overwriting or deleting
saved tender and count history. Migration reversal is intentionally refused;
recovery requires a verified compatible release or backup, not history deletion.

Opening floats, actual tender/change, cash/card/mobile-money recording and immutable
closing snapshots are newly authorized persistence. Cash additions/removals are
attributed closing totals with mandatory explanations, not a new general cash ledger.
Expected cash is opening float + net completed cash sales + additions − removals.
Counted cash − expected cash gives the variance. Uncounted sessions remain open.
Account locks serialize sale posting and closure; exact retries return the original
record and altered retries fail. Historical payment details are never fabricated.

Apply the normal Rails migrations to the intended database after taking an appropriate
backup; never reset, seed or force-load a schema over existing data. Existing review
and fresh-install migration checks were performed in isolated databases.

## Verified workflows and evidence

Actual Google Chrome was used against Rails, with fictional data, at 1440×900,
768×1024 and 390×844; Cashier also at 1280×800. Evidence includes product CRUD and
publication; stock adjustment/transfer; procurement receiving and duplicate protection;
customer checkout and fulfillment; contact and expense corrections; role assignment;
cash/card/mobile-money sales; atomic failure and duplicate posting; balanced, shortage
and overage counts; messages; notifications; registration; profile/settings; and
login/logout/re-login for every authenticated view. Invalid credentials produce a
visible error and the expected 422, not an unexplained successful-login failure.

Controlled POS totals were KES 900 across six receipts: KES 700 cash, KES 100 card,
KES 100 mobile money. Cash tendered was KES 2,750, change KES 2,050. The controlled
cashier closing calculation was 1,000 + 500 + 50 − 20 = KES 1,530. Separate shortage
and overage counts were −1 and +1; noncash receipts did not increase drawer cash.

Full isolated regressions: SQLite **640 examples, 0 failures**; PostgreSQL
**650 examples, 0 failures**, including existing and new concurrency tests.
RuboCop: **528 files, no offenses**. Eager loading passed. Importmap audit found
no vulnerable packages. Brakeman retains two pre-existing warnings for environment
variable-name constants in unchanged Stripe-provider code; no new warnings or
suppressions. Bundler-audit is unavailable in the existing bundle and was not installed.
No new production image was built or certified during this interface task.

Business forms use an Inventory-only Turbo dialog wrapper and retain their existing
validated routes, required fields and persistence. Cancel returns to the original
listing; server errors stay visible in the dialog. Direct links retain accessible
full-page fallbacks.

The browser found and verified fixes for a Help rendering error, omitted legacy
standalone analytics sales, and an Inventory
reply form emitting `[message][body]` instead of `message[body]`. The latter has an
Inventory-specific template and a regression test that submits the rendered field;
the original shared template and messaging business logic remain unchanged.

Reference captures: **305**. The route register covers **74 implemented Inventory
GET patterns**, including two binary exports verified in Chrome. HTML pages and
meaningful states have desktop/tablet/mobile evidence. Route coverage, per-role
coverage, screenshot counts and limitations are machine-readable; rendering coverage
must not be confused with manual visual acceptance or every possible record/filter
combination. Earlier workflow screenshots retain their chronological before/after
states; the final compact stock-table captures supersede earlier wrapped tablet rows.

Local, ignored evidence entry point:
`tmp/inventory-implementation/evidence/index.html` (served locally at
`http://localhost:3393`).
Its `screenshot-manifest.json`, `complete-page-coverage.json`, `route-coverage.json`,
`functional-results.json` and `verification-results.json` provide the detailed register.
Generated evidence, fictional databases, private harnesses and image files are not
committed. Existing Property/Patient evidence is retained.

## Explicit limitations for manual acceptance

- Guest shopping retains the existing sign-in requirement before cart/checkout.
  The cart remains single-merchant; a second merchant is rejected rather than silently
  changing order grouping or reservation rules.
- Inventory has no self-service password-recovery engine, general compose-new-message
  workflow, customer phone field, staff-personal-edit workflow or email invitation
  engine. Existing team management adds existing identities. These reference
  interactions are recorded as unavailable, not simulated.
- Business create/edit links use contextual dialogs with Save/Cancel and retained
  validation. Direct URLs retain full-page fallbacks. Necessary existing fields can
  make forms longer than the prototype demonstration dialogs.
- Real product photographs are used when attached. Missing imagery stays explicitly
  absent; fictional prototype photography and prices are not production records.
- Existing service, physical-count and historical-document pages are retained; some
  have no prototype equivalent. PDF/CSV content was verified in Chrome, with no
  claim of screenshot comparison for binary downloads.
- Ambiguous legacy supplier-message notifications lack conversation provenance;
  they are withheld from limited Employee and dual-purpose shopping contexts rather
  than exposing private procurement information. No notification records are deleted.
- Refunds, count amendment engines, accounting and electronic payment processing
  were not introduced. Final visual acceptance remains the user's decision.

## Local review and preservation

Current review: `http://localhost:3391`, running from the normal checkout with the
preserved isolated fictional database `/tmp/inventory-implementation-review.sqlite3`.
The existing `storage/uat_inventory.sqlite3` was read only, not replaced or migrated.
All pre-existing copied rows were preserved; restart verification compared hashes
and row counts for all 88 database tables and verified attachment retrieval.
Existing Property/Patient application files, tests and deployment settings are unchanged;
full adapter regressions exercise their existing protections.

To restart this review intentionally, select Ruby 3.4.13 through the existing mise
installation, then use the external review database explicitly:

```sh
APP_PRODUCT=inventory RAILS_ENV=development \
DATABASE_URL=sqlite3:/tmp/inventory-implementation-review.sqlite3 \
bundle exec rails server -b 127.0.0.1 -p 3391 --pid /tmp/inventory-current-review.pid
```

Do not run another server on that port while the review process is already running.
Review-account instructions are supplied privately in the handover; passwords are
not stored in this document. No Git push or deployment is performed by this work.
