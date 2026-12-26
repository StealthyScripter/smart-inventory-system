# Merchant interface reorganization — completion register

Starting revision: `efc10df`. Scope is the authorized Inventory Owner/Manager UI and navigation reorganization, not a reopening of the feature backlog. The pre-existing `db/schema.rb` diff is excluded. No model, stock-posting/transaction service, migration, Patient or Property implementation was changed; customer and guest templates retain their original branches.

## Approved reference and layout

Owner-authorized Sites version 1, source `c30304fda24e6a9c24c5db2ae456a28e90481162`, of [the approved merchant prototype](https://smart-inventory-merchant-workspace.lightactor64.chatgpt.site) was inspected. Its saved screenshot and locally rendered source were compared with the Rails pages, including Dashboard, MyStore, Transactions, Contacts, Messages and Profile. The hosted prototype was neither edited nor published.

The Rails interface uses the reference's dark green sidebar, mint active state, pale background, straightforward typography/spacing, six primary entries, nested horizontal tabs, readable scrolling tables, consistent pagination and uncluttered forms. Mobile navigation scrolls horizontally; tables scroll within their containers instead of compressing record names into narrow columns. Advanced stock, import/export and bulk actions remain expandable. Existing Employee/specialist permissions and their separate operational workspace remain intact.

## Navigation and reuse

| Primary | Tabs / existing workflow |
|---|---|
| Dashboard | Exactly Listings, Pending orders and Today's transactions; low stock, pending records and actual recent stock activity below |
| MyStore | POS (existing manual sale), Products, Inventory |
| Transactions | Completed sales (read-only, existing printable detail), Store orders (existing purchase/procurement orders), Customer orders (existing fulfillment), Expenses (unavailable) |
| Contacts | Scoped existing supplier records and customers from the selected business's orders; existing authorized company edit, customer contacts read-only |
| Messages | Existing Inbox and Notifications, scoped to their existing participants/users |
| Profile | Opens the existing company form directly; Edit company profile, Team, Locations, Settings, Help, Contact us, Sign out. Permissions still control actions; unavailable entries are disabled. The legacy profile route remains accessible. |

Marketplace Listings is absent from the new merchant navigation, and Products has no Marketplace column. Existing catalog/publication, services/bookings, analytics, saved forecast, historical sales and other routes were retained; removing navigation did not delete their functionality or records. Public catalog/customer shopping was not redesigned.

Inventory defaults to all products, including local/unpublished products and products without an assigned stock row. Published uses the actual `Product.publicly_listed` scope; Local only is its complement, not a guess from `marketplace_status` alone. The green dot uses the same predicate and has an accessible label/legend. Location balances, adjustments, receipt/issue, holds, pack conversions, transfers, movements and publication use the original endpoints/permissions/services.

Owner/Manager merchant sign-in routes already select their business; generic non-customer owner/manager sign-in now enters operations or the existing multiple-business selector. Explicit customer sign-in and active shopping behavior remain unchanged. New navigation grants no roles.

## Dashboard definitions

- Listings: public product listings divided by total merchant products. Service listings are not silently mixed into the product count.
- Pending orders: distinct order IDs with pending fulfillment lines for this merchant. Value sums those pending line price snapshots, grouped by stored currency; an order with two lines counts once.
- Today's transactions: existing `SalesTransaction` records on the current UTC day at authorized business locations. Completed manual/POS sale amounts are summed once. Stock-movement sale legs and marketplace order lines are not counted again as manual sales. Unknown historical amounts display **Value unavailable**, not fabricated zero.

No stock arithmetic, transaction processing, payment behavior, finalized-record mutation, role policy, data rewrite or schema change is introduced by these read-only presentation queries.

## Prototype differences required by existing functionality

- The existing sale endpoint posts one product per transaction. Category buttons select that product; quantity and total can be adjusted before posting through `StockPosting#sell!`. No multi-line POS cart/transaction grouping or payment mechanism was created.
- Store orders reuse existing procurement rather than inventing a second store-order engine.
- There is no expense ledger, separate vendor address-book CRUD or merchant editing of customer accounts. Existing contacts are displayed; no fake records, creation forms or new permissions were added.
- Help/Contact us have no implemented destination and remain disabled, as in the existing application. Team/settings retain their existing account-type and role restrictions.
- Completed-sale rows expose the existing read-only View/print route, with no edit/delete controls. Historical correction/stock endpoints remain unchanged.

## Verification

- Baseline: **506 SQLite examples, zero failures**. New coverage adds six UI/workflow examples; final full adapter results are recorded below.
- Focused checks cover exact primary navigation, three authoritative metrics and unknown-price handling, no line double counting, pagination/search, actual publication state/green dots, no nested product forms, scoped contacts/employee denial, unchanged POS posting and Owner/Manager/customer redirects.
- Older visual expectations were updated only for the requested labels/layout/actions; stock balances, pricing, retries, ownership, lower-role denial and customer/guest expectations remain covered. The customer-profile expectation block was retained unchanged.
- Actual browser: **44 page/role/viewport checks** (Owner: twelve pages at 390/768/1440; Manager: four pages at 390/1440), with screenshots inspected against the approved reference. A further ten focused rendered checks inspected final Dashboard/Products/Inventory/POS/company form at mobile/desktop.
- Real browser interactions passed: category selection, quantity change and total preview, CSRF-protected existing POS submission, read-only completed history, CSRF-protected product duplication, published/local filtering/indicators, and direct company-form navigation with seven Profile tabs. Only fictional UAT records were used. Browser runtime exception checks and bounded page-width checks passed; this is not accessibility certification.
- No live deployment, new dependency, migration, database reset or production data access. Temporary prototype source, screenshots, browser logs and fictional databases stay untracked/ignored.

### Final verified results

- Full SQLite: **512 examples, 0 failures**; PostgreSQL: **516 examples, 0 failures**, including the existing stock/financial concurrency cases and all Patient/Property regressions.
- **441 Ruby files lint clean**; eager loading and `git diff --check` passed. **34 relative documentation links** resolved. Default Brakeman: **0 warnings/errors, one unchanged ignore**; importmap audit: **no vulnerable packages**. No dependency changed.
- Final real-browser pass repeated all **44 role/page/viewport cases**; supported UI interactions and ten additional focused mobile/desktop renderings passed. Prototype source/rendered pages and representative final screenshots were inspected. Temporary servers were local preview only; the hosted reference was not modified or deployed.
- Only the pre-existing `db/schema.rb` working-tree change is excluded from delivery. No model, service, migration, Patient/Property file or customer-specific view was changed. Shared layout/notification code selects the existing customer branch outside the new merchant workspace.
