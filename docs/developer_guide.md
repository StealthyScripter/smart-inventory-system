# Developer manual

Use the [user workflows](user_guide.md) to reproduce a problem, the [coverage audit](feature_inventory.md) to distinguish missing functionality from regressions, and [manual checks](manual_test_scripts.md) to verify the fix.

The current frozen-pilot production runtime is Ruby **3.4.13**, as recorded in `.ruby-version`. Older installation-version references below describe historical workstation setup; use the current lockfile/runtime for release checks. See [final acceptance evidence](acceptance_review_register.md) and the existing deployment runbook for current results.

## Local development

Work from the directory containing `Gemfile`. This checkout runs directly with Ruby 3.4.4, Bundler 2.6.7, SQLite and native build tools. The repository contains a Dockerfile but no standalone Compose project. No outer workspace or JavaScript build command is required for the normal importmap workflow.

**Windows PowerShell on this machine** — activate the installed Ruby for the current shell. Skip this block if using another Ruby installation. The local runtime lives in ignored temporary storage. Copying the repository or clearing `tmp` will not preserve it.

```powershell
$env:Path = "$PWD\tmp\ruby\bin;$env:Path"
ruby -v
bundle -v
bundle check
ruby -rsqlite3 -e "puts SQLite3::SQLITE_VERSION"
```

For a fresh installation use a Ruby distribution with native compilers (RubyInstaller with Devkit on Windows) and libyaml development files. Install Bundler with `gem install bundler -v 2.6.7` if needed. Run `bundle install` when dependencies are missing. Retain the Windows and Linux platforms in `Gemfile.lock`.

**Before database commands**, check `RAILS_ENV` and whether `DATABASE_URL` is set without printing credentials. Use a local development environment. Defaults in [database.yml](../config/database.yml) are `storage/development.sqlite3` and `storage/test.sqlite3`. A new database loads demo users, inventory, services and transactions through [seeds](../db/seeds.rb), `AccountBackfill` and `DemoMarketplaceSeed`. Set `DEMO_SEED_CREDENTIAL` before initialization to override the demo password. Reseeding can overwrite data and reset credentials. Never point demo setup at live data.

```sh
ruby bin/rails db:prepare
ruby bin/rails db:migrate:status
ruby bin/rails server -b 127.0.0.1 -p 3000
```

Check `/up` for boot health and `/` for actual page rendering. Check `/catalog` for data. Stop a foreground server with Ctrl+C. If port 3000 is occupied, identify the existing listener or use `-p 3001`. On Windows use `Get-NetTCPConnection -LocalPort 3000 -State Listen` and verify the owning process before stopping a background instance.

### PostgreSQL verification

SQLite remains the default. To exercise PostgreSQL 17, use a separate test shell and an empty dedicated database named `smart_inventory_test`. Set `RAILS_ENV=test` and `DATABASE_URL=postgresql://inventory_test@127.0.0.1:5432/smart_inventory_test` with the correct local port and credentials supplied separately. Never use an existing business database for schema loading.

1. On the **empty test database only**, run `ruby bin/rails db:schema:load`.
2. Confirm the adapter with `ruby bin/rails runner "puts ActiveRecord::Base.connection.adapter_name"`. Expect PostgreSQL.
3. Run `bundle exec rspec`. Close the shell and run the suite again with SQLite. The two jobs in [CI](../.github/workflows/ci.yml) check both adapters. Schema loading does not migrate existing data.

### Local build issues

- For `psych` errors check libyaml headers and libraries. This machine used a locally compiled libyaml 0.2.5 under `tmp/yaml-0.2.5`. With that directory present set `$env:BUNDLE_BUILD__PSYCH="--with-libyaml-dir=$($PWD.Path.Replace('\','/'))/tmp/yaml-0.2.5"` before installing. Repair package-manager trust errors before relying on its packages.
- For `sqlite3_native` load errors test the extension separately with the command above. This Windows installation used a source build of sqlite3 gem 2.7.4 in place of its incompatible prebuilt extension. Reinstalling gems can undo that local fix. On a fresh machine prefer a compatible Ruby/Devkit build. If needed, test `gem install sqlite3 -v 2.7.4 --platform ruby --no-document` and verify **under Bundler** with `bundle exec ruby -rsqlite3 -e "puts SQLite3::SQLITE_VERSION"`. Bundler can still select the prebuilt variant. Check `bundle info sqlite3` before assuming the source build is active.
- If Puma prints “Listening” then exits with `IO.pipe` permission denied, check process restrictions. The local server needed a normal Windows session outside the restricted shell. Verify with HTTP. Windows signal warnings alone do not imply failure.

## Follow a request

Start with `ruby bin/rails routes -g orders`, then read the matching action, inherited filters, permitted parameters, scoped query and template. Rails 8.1.1 renders ERB in `app/views`. Shared partials and layouts supply navigation. Inspect `app/javascript` and `config/importmap.rb` for Turbo and Stimulus behavior. For a form failure compare its method, parameter nesting, button and redirect with the controller. A redirect may contain an error flash.

### Identity and scope

[ApplicationController](../app/controllers/application_controller.rb) requires login by default. Public discovery and registration controllers skip it. Sessions reset on login/logout and store `user_id`. `/signup` creates a default guest. Dedicated customer and merchant registration actions create an owner, account and profile transactionally. Merchant registration also creates a draft supplier. A login context influences the redirect only.

1. Check `User#role` and [Authorization](../app/controllers/concerns/authorization.rb) for platform actions. Customer controllers require customer role. Admin moderation and reports require admin. Admin users and analytics use the broader admin/regional manager gate. Regional managers cannot edit privileged peers.
2. Inspect active memberships on active accounts. Customer selection uses the first active customer membership. Merchant selection uses the session account ID, validated against active memberships, active merchant accounts and supplier-backed profiles on each request. With multiple shops and no selection, `/merchant/accounts` requires an explicit choice. A revoked selection cannot silently fall through to another shop. [AccountMembership](../app/models/account_membership.rb) defines permissions. Enterprise settings and members add account-type checks. Preserve the last active owner/admin.
3. [Merchant::BaseController](../app/controllers/merchant/base_controller.rb) combines account ownership with supplier links. A merchant profile points to a supplier. Supplier users can also have legacy links through `SupplierUser`. Only supplier links without a merchant profile can provide legacy access when there is no active selection or eligible membership. Test both paths before changing membership or suspension behavior. Check the scoped record query as well as the portal entry check.
4. Customer orders, carts and bookings use the signed-in user. Never infer ownership from a submitted ID. For back-office stock distinguish `accessible_locations` from the broader `viewable_locations` used by filters.

### From catalog to delivery

| Stage | Code and persisted result |
|---|---|
| Discover | `CatalogController#index` uses `SearchService`. Detail uses `Product.publicly_listed`. Check public product status, marketplace/both scope, an active public product listing and the product ID. `RecommendationService` supplies related results. Service listings have separate public status and visibility. |
| Edit | `Merchant::ProductsController` checks supplier assignment, saves the product and synchronizes listing fields. Create initializes stock at existing locations with the same account. The `Location` creation callback applies the same ownership rule to product selection. `Product#ensure_marketplace_listing` only creates a missing eligible listing. `MerchantProductOperations` bulk updates bypass callbacks. CSV uses exact headers and supplier-scoped SKU matching, saving each row separately. |
| Count | Both inventory forms send absolute counts and the displayed starting count. [StockPosting](../app/services/stock_posting.rb) locks the product and level, checks the starting count and reservations, and writes the balance and movement atomically. Use `StockMovement#signed_quantity` for new movements. Legacy rows without before/after balances return nil. |
| Transfer | POST `/merchant/inventory/:id/transfer` takes a source stock level ID and a destination location ID. `StockPosting#transfer!` writes two movements in one transaction. Check the matching `:out` and `:in` operation keys and confirm that signed quantities sum to zero. A retry must reuse the original token. Reproduce rollback and duplicate requests with `spec/requests/merchant_transfers_spec.rb`. |
| Checkout | `CartItem#unit_price` uses sale price, public price, then product selling price. Cart writes and checkout lock the cart. Checkout rechecks active status, a single supplier, current public availability and prices. [CheckoutService](../app/services/checkout_service.rb) rejects empty carts, snapshots item price, quantity, supplier and merchant account, creates a pending order and marks the cart checked out in one transaction. The redirected page loads a new active cart. Stock is neither reserved nor deducted here. |
| Pay | `PaymentsController` scopes the order to the buyer. `PaymentService` delegates to the provider registry. A start creates a pending payment in the order currency. Marking it paid changes a pending order to confirmed without changing stock. A late payment preserves fulfillment progress. Failed changes the payment only. Multiple starts can create separate payments. |
| Confirm | `Merchant::OrdersController#update` takes an **order item ID**. The processing action in [FulfillmentService](../app/services/fulfillment_service.rb) locks the order and its pending lines, checks single-shop ownership and allocates in product ID order. `StockPosting#confirm!` deducts available units from the best stocked sites first. Each sale references the item and source site. A shortage rolls back the entire order. |
| Ship and cancel | Migration `20261223030000` records `stock_confirmed_at`, shipped and cancelled quantities. Confirmed lines use increasing cumulative shipment totals. Cancellation skips units shipped in allocation order and reverses the rest at original costs. Legacy packed lines without a confirmation marker still deduct once on full shipment. Never infer stock deduction from payment status. Inspect `spec/requests/order_management_spec.rb` before changing these transitions. |
| Summarize | All delivered → delivered, any shipped → shipped, all packed → packed, any processing → processing, otherwise the previous order state remains. Inspect every item for mixed or cancelled orders. State changes can trigger in-app notifications and email jobs. |

### Other workflows

- **Payments** — `POST /webhooks/payments/manual` uses the raw body, `X-Manual-Signature` and `MANUAL_PAYMENT_WEBHOOK_SECRET`. The API controller delegates verification to the provider. `PaymentWebhookService` reads `id`, `type` and `payment_reference`, checks provider agreement and skips processed provider/event IDs. Inspect `WebhookEvent` and `Payment` separately. Invalid signatures return 401, handled parsing/lookup errors return 422 and an unsupported event can be recorded as rejected despite HTTP 200. Test `payment.paid` and `payment.failed` through the payment specs. The Stripe adapter checks configuration and generates a local reference. Configuring keys alone cannot collect money.
- **Services** — `ServiceBookingsController#create` creates a booking then a quoted booking item and sends notifications. These writes lack one enclosing transaction. Check for an existing booking after an error before retrying. `ServiceBooking::TRANSITIONS` controls scheduling and cancellation. Merchant updates notify the buyer. See customer orders and merchant service bookings controllers for receipt and estimate rendering via `SimplePdfRenderer`.
- **Trust and communication** — `ReviewsController` accepts owned order items. `Review` checks delivery and uniqueness. Conversation participants can read and reply. `NotificationsController` handles the inbox. Inspect `NotificationService`, `NotificationEmailJob` and mailers independently. `Admin::ModerationActionsController` records actions with target changes. Report disposition has a separate controller.
- **Analytics** — inspect `AnalyticsSummary` before interpreting a total. Customer purchase totals sum orders across statuses separately for each currency. `Account.currency` fixes the USD or KES base at registration. `Order.currency` stores the snapshot, and new payments must match. Existing rows default to USD. No exchange rates are applied. Run `ruby bin/rails db:migrate` before loading these fields. Merchant reports use supplier scopes. `AnalyticsCsvExport` formats portal downloads. Compare to source records before treating a total as paid revenue.

### Physical stock counts

Migration `20261223010000` adds count sheets and lines. `Merchant::StockCountsController` requires stock adjustment permission and scopes counts to the selected account and location. `StockCount.start!` snapshots existing assigned stock levels. `post!` locks the sheet, products, site and balances in a transaction. It compares level IDs and update timestamps before posting each line through `StockPosting#adjust!`. This catches intervening movements even when quantity returns to its initial value.

If a count fails, check site ownership, changes in level membership or timestamps, observed totals and reservations. Only open counts can be posted or cancelled. Variance is observed minus expected. Changed lines reference their adjustment. See `spec/requests/merchant_stock_counts_spec.rb`.

### Merchant receipts and issues

Both adjustment forms and manual issues require a reason for stock changes. The posting service rejects blank reasons before writing a balance. Receipts can omit the reason.

POST `/merchant/inventory/entries` requires `adjust_stock`. The controller scopes the product and location to the selected shop. `StockPosting#entry!` locks the product, location and level, adds a receipt or subtracts an issue and records the movement in the same transaction. Quantities are positive integers in base units. An entry token is scoped to product and actor. Retries with changed details are rejected. A fresh form creates a new token, so check history before resubmitting a request after a timeout.

Entry requests multiply `quantity` by `units_per_pack` before posting. Omitted sizes default to one. Both inputs must be positive whole numbers and their product must fit a signed 32-bit integer. Movement quantity stores the resulting base units. Migration `20261222020000` adds a nullable size snapshot. Historical entries with no size use one for retry comparisons.

Migration `20261223050000` adds dated, immutable `UnitConversion` records. Catalog managers create versions in product edit. When a saved pack is selected, the posting service scopes it to the product and uses its multiplier. It rejects future and superseded versions for new entries. Each movement retains the conversion reference and exact multiplier.

Run `spec/requests/merchant_stock_entries_spec.rb` for pack conversions, the 100/20/5 scenario, retries, reserved stock and permission failures. Creating a site initializes zero balances for existing products. Create the site first to test the missing-level path.

### Merchant reorder warnings

`Merchant::DashboardController#low_stock_products` selects products whose combined available stock is strictly below their reorder point. The five lowest available counts appear first, with ties resolved by product ID. Check reserved quantities across all sites if the on-hand total looks healthy. The threshold test in `merchant_stock_entries_spec.rb` covers reservation and release.

### Manual reservations

`Merchant::ReservationsController` requires `adjust_stock` and a merchant-owned level. `StockPosting` locks the product, location and level before evaluating availability. Creating or releasing a hold updates the reserved count and its reservation record in one transaction. Inspect the actor, token, release actor and timestamp in `stock_reservations`. Release is for the full hold. A replay of the original token after release cannot reopen it.

Migration `20261222030000` leaves pre-existing reserved totals intact. Do not recompute them from new reservations alone. Reservations leave on-hand stock unchanged, so they have no movement rows. Levels with reservation records cannot be destroyed through the model. D05 confirmation deducts physical stock independently.

Migration `20261223040000` adds optional UTC expiry and a release reason. After commit, a timed hold schedules `ExpireStockReservationJob` with its ID. An automatic release has no human release actor. The release path locks the same rows as a manual release and skips completed holds. Access to release history requires stock adjustment permission. See [worker checks](jobs_and_workers.md).

Run `bundle exec rspec spec/services/stock_reservation_concurrency_spec.rb` against isolated PostgreSQL. This example uses two independent connections, committed fixtures and scoped cleanup. It runs only on PostgreSQL. The expected outcome is one five-unit hold and one insufficient-stock error.

### Merchant movement history

Migration `20261223020000` adds nullable unit cost and currency to movements. `StockPosting#post!` copies the product cost at posting, including both transfer legs. Never backfill unknown historical costs from today's catalog. Cost display requires `manage_catalog` as well as inventory access. This field records the catalog value and does not calculate weighted average valuation.

GET `/merchant/inventory/:id/movements` takes a stock level ID and requires `view_inventory`. The controller checks the product, location and level against the selected shop, then matches movements for that account and product with the site as source or destination. Check these IDs first if a movement is missing. Pages show 25 rows ordered by descending movement date and ID. Never infer signed changes from a legacy unsigned quantity.

## Diagnose and repair

Reproduce with a disposable record and note role, path, status, record IDs and the last successful step. Inspect `log/development.log` with `Get-Content log/development.log -Tail 80` or `tail -n 80 log/development.log`. Filter secrets and personal data. Find the first application frame. Use `ruby bin/rails console --sandbox` for local investigation. Sandbox rollback does not undo external effects. The following reads assume you substitute real local IDs.

```ruby
product = Product.find(123)
product.attributes.slice("marketplace_status", "listing_scope", "supplier_id", "account_id")
product.marketplace_listing&.attributes&.slice("status", "visibility", "listing_type")
Product.publicly_listed.exists?(id: product.id)
product.stock_levels.pluck(:location_id, :current_quantity, :reserved_quantity)
order = Order.find_by!(order_number: "REPLACE_WITH_LOCAL_NUMBER")
order.order_items.pluck(:id, :product_id, :quantity, :fulfillment_status)
order.payments.pluck(:id, :provider, :status)
```

| Symptom | First check | Regression spec in `spec/requests/` |
|---|---|---|
| Redirect, 403 or scoped 404 | Session, role, membership, active account, supplier and location scope | `merchant_access_control_spec.rb`, `authorization_spec.rb` |
| Visible in inventory only | Check both records above, bulk edit path and discovery filters | `marketplace_listing_separation_spec.rb` |
| Wrong count or failed shipment | Compare per-location stock, prior item status and sale movement. Reproduce rollback on insufficient stock | `inventory_spec.rb`, `merchant_order_tracking_spec.rb` |
| Empty checkout or pending payment | Locate the submitted order, payment and event before retrying | `cart_and_checkout_spec.rb`, `payments_spec.rb` |
| Booking update fails | Compare requested transition, supplier and booking items | `service_bookings_spec.rb` |
| Missing email | Verify notification, job enqueue, worker, delivery configuration and job errors independently | `notifications_spec.rb` |

Write a failing example first. Fix the narrowest responsible query, guard, service or view. Assert the response **and** persisted effects, including no changes on denied or failed requests. Re-run the reproduction and nearby cases with different owners. For corrections to real data, back up first, rehearse on a copy, reconcile counts and preserve movement history.

## Verify and maintain

### Rehearse inventory migration

On a quiescent, isolated development or test copy, run `ruby bin/rails inventory:readiness`. The [audit](../app/services/inventory_readiness_audit.rb) prints JSON containing counts, exception IDs and current/reserved balances keyed by account, product and location. Keep the report private. The command does not backfill, reserve or repair records. A successful exit means the report ran. Inspect every nonempty issue list before migration.

Reconcile supplier-only products against the linked merchant profile. Resolve conflicting product, stock and location ownership before adding constraints. Verify physical counts separately because legacy adjustments have unsigned quantities. Compare the same keys and open transaction counts after migration. Use `bundle exec rspec spec/services/inventory_readiness_audit_spec.rb` for the fixtures.

### Test commands

Use a dedicated test shell with no external database override. RSpec defaults to test only when `RAILS_ENV` is unset. In PowerShell set `$env:RAILS_ENV='test'` or in a POSIX shell use `export RAILS_ENV=test`. Close that shell after testing.

```sh
ruby bin/rails db:prepare
bundle exec rspec spec/requests/cart_and_checkout_spec.rb
bundle exec rspec
ruby bin/rails zeitwerk:check
bundle exec rubocop
bundle exec brakeman
```

- **Schema** — inspect `db/schema.rb` and existing migrations. Generate a new migration, test `ruby bin/rails db:migrate` on a copy, review schema and indexes, test rollback there where reversible, then migrate forward again. For legacy imports inspect `AccountBackfill` and rehearse `ruby bin/rails accounts:backfill` on a copy. Compare memberships, account types and supplier links afterward.
- **Runtime** — production config separates primary, cache, queue and cable databases. Check `config/environments/production.rb`, `config/database.yml` and `config/queue.yml`. Solid Queue needs a worker (`ruby bin/jobs` or the configured Puma plugin). Match `ACTIVE_STORAGE_SERVICE` to `config/storage.yml`. Include local uploads or the configured object store in recovery plans.
- **Recovery** — stop writers or use a database-consistent snapshot. Keep databases, uploads and required configuration recoverable. Restore to an isolated environment, check migration status, counts, sample attachments, access boundaries and a test order before switching traffic. Never use reseeding as recovery. Keep demo accounts and test callbacks out of production.
- **Release** — review diffs and passing tests, repeat [role walkthroughs](manual_test_scripts.md), and check HTTP health, catalog, queue and logs after deployment. Keep the previous build and a schema-compatible rollback plan. Update the affected manual when behavior changes.

## Run the three basic applications

The [immediate release scope](suite_mvp_plan.md) is ten basic modules. The same Rails source runs as independent installations. `bin/suite` chooses an application, separate local SQLite database, product landing page, session cookie, port and PID file. Existing `bin/rails` behavior and `storage/development.sqlite3` remain available. Do not set `DATABASE_URL` to an existing business database when initializing a new installation.

```sh
bundle check
ruby bin/suite inventory db:migrate
ruby bin/suite property db:migrate
ruby bin/suite patient db:migrate
# Run each command below in a separate terminal:
ruby bin/suite inventory  # http://127.0.0.1:3000
ruby bin/suite property   # http://127.0.0.1:3001
ruby bin/suite patient    # http://127.0.0.1:3002
```

These migrations do not seed or overwrite the original database. Register through each application's landing page; accounts and passwords are independent. The launcher accepts Rails arguments, for example `ruby bin/suite property server -p 3101 --pid tmp/pids/property.pid`. Run `ruby bin/suite company db:migrate` and `ruby bin/suite company` for the company homepage on port 3003. The company page also exists at `/company`; product pages exist at `/apps/inventory`, `/apps/property` and `/apps/patient`. The existing marketplace remains at `/home` and the unconfigured root.

For subdomain deployment, use separate releases of the same image. Set `APP_PRODUCT=inventory`, `property`, `patient` or `company` and `APP_HOST` to the matching subdomain before rendering `config/deploy.yml`. The config chooses distinct service names and storage volumes. Provision independent database URLs, secret keys, attachment storage, queues and backups per release. Keep cookies host-only; the application also uses a separate cookie name per product. Configure `INVENTORY_APP_URL`, `PROPERTY_APP_URL`, `PATIENT_APP_URL` and `COMPANY_APP_URL` in each deployed process for cross-subdomain marketing links (otherwise links use local paths). No live deployment or DNS change is performed by local setup.

The historical ten-module baseline used generic owner/admin/manager memberships for Property and Patient. This is superseded by explicit ClinicMembership/PatientAccess and PropertyMembership/TenantAccess; Inventory or platform roles grant neither clinical nor tenancy access. Lookups and relationship selectors use the selected account, including submitted foreign IDs. A configured product process rejects another product's Property/Patient workspace. Business settings apply to the selected account; existing enterprise team management and account switching are reused.

The new tables are additive and reference accounts. Tenant property changes are blocked after rent exists; rent identity (tenant/month) is fixed after creation. Rent has a unique tenant/month key, amount constraints and stale-form protection. Editable domain forms carry an optimistic lock version. Consultations retain immutable patient, author, date and notes, with no update/delete routes. Clinical/tenancy form parameter contents are filtered from logs. All new date/time inputs use UTC.

Verification: `RAILS_ENV=test bundle exec rspec spec/requests/basic_suite_spec.rb spec/requests/basic_sales_spec.rb`; use the full suite and Zeitwerk check as usual. Use a separate empty PostgreSQL test database for adapter and concurrency checks as described above. Do not run test schema loading against a development database.

Baseline verification on 24 December 2026: full SQLite suite 413 examples passed; full isolated PostgreSQL 17 suite 414 examples passed (including the PostgreSQL-only concurrency case). Zeitwerk, 304-file RuboCop, importmap audit and Brakeman passed with zero active warnings and one pre-existing suppression. Independent processes on local ports 3100/3101/3102 returned HTTP 200 at their product roots; headless Chrome completed the core workflows at 390px. Browser checks exposed a required SKU field despite server-side generation and overlapping navigation/sale controls; the form now permits generated SKUs and uses existing form grouping. Production DNS/TLS, deployment and complete keyboard testing were not performed.


## Smart Patient application

Patient is a Rails/ERB domain with explicit `ClinicMembership` roles, independent `PatientAccess` identities, historical observations/encounters, versioned care plans/medications and manual clinic billing. The initial MVP's generic merchant-role gate, fixed units and 100-row chart limit are superseded. See [current completion evidence](patient_completion_register.md), [measurement conventions](patient_measurements.md) and the clinical access/care/billing sections below. Inventory or Property roles do not grant clinical permissions.

Run independent installations from the project root:

```sh
ruby bin/suite inventory db:migrate
ruby bin/suite inventory      # http://127.0.0.1:3000
ruby bin/suite property db:migrate
ruby bin/suite property       # http://127.0.0.1:3001
ruby bin/suite patient db:migrate
ruby bin/suite patient        # http://127.0.0.1:3002
```

Run each server in its own terminal. `bin/suite` selects separate development SQLite files and product-specific cookies. Do not reseed existing databases. Patient root/landing: `/` or `/apps/patient`; staff sign-in `/patient/sign_in`; patient sign-in `/patient/portal/sign_in`. For a subdomain deploy with `APP_PRODUCT=patient`, its own `DATABASE_URL`, persistent storage, session secret, HTTPS host and configured mail delivery. Product guards protect private Patient/Property routes; production DNS/TLS and SMTP delivery must be configured by the operator.

Use `RAILS_ENV=test`, a dedicated test database and `bundle exec rspec`. Run the full SQLite suite serially at the standard isolated `storage/test.sqlite3` path (the Inventory location-split rehearsal intentionally rejects arbitrary SQLite override paths). A clean source directory with its own default test database can verify a complete fresh chain without changing the working installation. PostgreSQL concurrency tests require a dedicated database whose name ends in `_test`; use `SCHEMA=/tmp/patient-postgresql-schema.rb` to keep adapter-specific schema exports separate. Never drop or load schemas into an application database.

Clinical request contents are filtered from parameter logs and private responses are not cached. Avoid SQL debug logging on live patient installations. CSRF remains enabled; `same-origin` referrer policy is required for ordinary Chrome form submissions. Shared importmaps use session-bound CSP script nonces, allowing Stimulus/Turbo without enabling arbitrary inline scripts. Print buttons use the existing Stimulus print controller.

## Inventory restoration: complete fresh migrations

The historical users/location dependency is corrected without rebuilding existing databases. `CreateLocations` creates the nullable manager reference first; `CreateUsers` adds its foreign key after the users table exists. Already migrated installations skip both historical migrations and retain their existing foreign key. Both full fresh SQLite and PostgreSQL chains and baseline-schema upgrade rehearsals have passed. CI now exercises full fresh migrations on both adapters instead of using schema loading alone. Schema loading remains supported for empty disposable environments.

For a fresh, dedicated test database use `RAILS_ENV=test` and its explicit isolated `DATABASE_URL`, then run `bundle exec rails db:migrate` and `bundle exec rspec`. Do not drop, reload, or reseed an existing application database. The Inventory restoration register records database rehearsal details and the separate application completion gate.

## Inventory restoration implementation

See [the Inventory completion register](inventory_completion_register.md) for historical evidence, exact checks and the application approval gate. Inventory retains its existing marketplace controllers/ERB, merchant organization relationships, AccountMembership permission map, customer cart/order models and StockPosting/FulfillmentService engines. `/workspace` switches the session's Inventory context after independently checking eligibility; it does not mutate memberships. Customer-context sign-in takes priority over an incidental merchant membership, and customer registration links remain customer-specific under `APP_PRODUCT=inventory`.

Discovery uses the same active/public listing and product-scope checks in SQL and boolean helpers, excludes withdrawn/inactive sellers, and limits draft shops to already published catalog data. Known-stock checkout validation locks products in ID order and preserves the established confirmation-time stock deduction. Zero tracked stock and unknown legacy stock are distinct. Order-value reports include all statuses and are not collected revenue. Merchant analytics/report CSV requires `manage_orders`.

Migration `20261224030000` preserves existing purchase rows/lines, backfills their supplier-backed account and immutable business currency (legacy unowned rows retain USD), and adds optional receipt location/time/token. Missing historical receiving details are not reconstructed. New purchase costs are decimal snapshots. Purchase receipt posting is atomic, locks order/products/locations, retains movement/audit references and rejects competing/changed retries. Legacy `/purchase_orders` uses the same controller/service behavior with the established platform gate. Read-only `/sales` and `/forecasting` restore removed historical screens with organization/location scoping; they do not reinstate destructive sale deletion or speculative forecast generation.

Both database CI jobs now run the complete fresh migration chain. Keep `spec/services/order_confirmation_concurrency_spec.rb` and `spec/services/stock_reservation_concurrency_spec.rb` on isolated PostgreSQL; they use committed fictional fixtures and scoped cleanup. Run the full suite on both adapters after shared authentication, visibility or posting changes. Keep each deployed product's database, storage and session secret/cookie context separate; no Inventory membership grants a new clinical or tenancy role. Patient/Property role expansion remains gated by explicit approval.


## Smart Patient explicit clinical access

The approved Patient completion workstream supersedes the MVP's shared merchant-role gate. `ClinicMembership` assigns physician, receptionist, triage, billing and administrator roles independently of Inventory/Property. Staff use `/patient/sign_in` and `/patient/workspace`; patients use `/patient/portal/sign_in` through an active `PatientAccess` identity. Healthcare sessions carry a separate version that changes during activation/recovery. Roles, identities, account status and revocation are checked on every request. Administration alone cannot read encounters or observations. Reception can register/schedule/check in; authorized triage can record vitals; physicians document care.

Migration `20261224040000` preserves existing records and explicitly grandfathers old active owner/admin/manager care access only for organizations already containing patients. Review those recorded legacy grants through Staff and permissions; future Inventory role changes do not change clinic permissions. A new practice created through `/patient/sign_up` starts with administration only, without an Inventory supplier/profile or clinical grant. To restore administration for an empty legacy practice, the operator may run `APP_PRODUCT=patient STAFF_EMAIL=<existing-authorized-user-email> ACCOUNT_ID=<legacy-practice-id> ruby bin/suite patient patient:bootstrap_administrator`; this checks the existing active owner/admin/manager relationship, adds administration only and audits the action. Never run it against an unrelated product database.

Invitations are expiring, one-use signed links shown only to authorized staff for private sharing after identity verification. Existing accounts must confirm their current password; invitations cannot replace shared credentials. New invited accounts choose their password. Portal access does not add account/staff memberships. Password recovery uses the existing mailer infrastructure and bounded, password-bound tokens; resetting credentials invalidates earlier healthcare sessions. For local Patient development, mail is written under ignored `tmp/patient_mail`; configure real SMTP through the deployment mailer settings when required. No actual external email is needed for fictional tests.

See the [Patient completion register](patient_completion_register.md) for increment results. The seven Patient modules are complete, with later narrow invitation-resend corrections documented in that register. Property was explicitly approved and completed separately; see its completion register.

## Clinical catalog and database history protection

The completion workstream supersedes the initial MVP's fixed-unit, latest-100 chart and model-only immutability limitations. See [measurement conventions](patient_measurements.md) for original/normalized values, verified conversion provenance, typed formats, append-only SQL protections, complete histories, sampling and portal release rules. Explicit schema loading reinstalls the same database triggers; normal request startup never executes DDL. Preserve composite ownership foreign keys and rerun the history-protection migration helper after later SQLite table rebuilds. Patient correction/review/release APIs always resolve the patient within the selected clinic and bind attribution server-side.

## Treatment and medication records

`ClinicalVersioned` requires an explicit physician actor and a reason for edits, recording complete immutable `ClinicalRevision` snapshots inside the same transaction. Treatment goals/tasks advance the parent plan's version so old release grants cannot reveal newly changed content. `ClinicalRelease.record_version` binds portal visibility to the exact current plan/medication version. All relationships retain clinic and patient ownership. Goal progress is descriptive arithmetic with canonical units; identical target/baseline or absent measurements yields unavailable progress. Medication supply uses documented quantity/days and never represents proven consumption. Feedback is append-only and requires the exact patient's active identity and released plan.

## Manual clinical billing and administrative reporting

`ClinicBilling` is the single invoice issuance/financial posting path. Invoice lines snapshot prices; line amounts round half up to two decimals, then invoice discount and configured tax are applied and rounded. Supported currencies are explicitly USD/KES/EUR/GBP/CAD/AUD (two decimal minor units); different currencies are never totalled together. Row locks serialize postings; a unique account/token identifies retries and changed payload reuse is rejected. Payment/refund/credit/debit entries are immutable; full reversals negate a single original entry and cannot be duplicated. Net cash, invoiced charges and balance remain separate. Issued invoice details/lines are protected by models and SQL triggers. No online collection or external provider is used.

`ClinicAnalytics` computes database-derived descriptive practice metrics, with period/provider/status semantics and denominators displayed in the report/export. Demographics and backlog are explicitly current snapshots. Missing timing/availability or recognition policy yields unavailable durations/utilization/revenue, rather than invented zeroes. Financial aging uses recorded invoice/entry dates through the selected end date, not a reconstructed view of what staff knew at that historical time. The PostgreSQL billing concurrency test uses committed fictional fixtures in an explicitly named isolated `_test` database, then transactionally disables only its history triggers for scoped fixture cleanup and restores them; no production bypass endpoint exists.

## Verified shared security dependency refresh

The Patient completion gate identified existing advisory findings and conservatively updated the lockfile, retaining Rails 8.1 and Puma 7. Rails 8.1.4.1 is an official [security release](https://discuss.rubyonrails.org/t/rails-security-releases-8-0-5-2-and-8-1-4-1/91802); [Rack 3.2.9](https://rubygems.org/gems/rack/versions/3.2.9) addresses the audited Rack branch. The full lockfile was checked against ruby-advisory-db commit `aca3f098a14d2897a9e1008ee420eb994760d4fc`, with no remaining reported vulnerabilities after updates. Dependency auditing was installed under `/tmp` for verification; no audit runtime dependency was added. Repeat against current advisories before deployment. All three applications share these changes, so full adapter suites and fresh/upgrade/schema checks are required.

## Smart Property workstream access

Property now uses explicit `PropertyMembership` (Property Manager) and independent `TenantAccess` (Tenant), not Inventory/clinical roles. New workspace registration creates neither merchant profiles nor generic account memberships. Existing evidence-backed access is backfilled only for accounts already containing property records. Use `/property/sign_in` or `/property/tenant/sign_in`, then `/property/workspace` for explicit context selection. Revocation/account status are checked on each request; recovery invalidates earlier Property sessions. New invitations choose a password; existing identities must confirm their current shared password. Local recovery mail uses ignored `tmp/property_mail` and `PROPERTY_MAIL_DELIVERY`; production SMTP remains operator-configured. The [Property register](property_completion_register.md) tracks increments and verification.

## Property documents and retained history

`PropertyLease` and `PropertyLeaseTenant` retain property/account ownership and multi-occupant relationships. `PropertyDocument` appends a new attachment row per upload; SQL triggers and model immutability preserve document metadata/messages. Its Active Storage parent-touch methods intentionally do nothing because the immutable document already has a recording timestamp. Public Rails blob/proxy/representation/disk controllers deny PropertyDocument files; authorized access uses `PropertyPortal::DocumentsController`, no-store, nosniff and sandbox headers. Other applications' public images keep their established routes. Uploads accept new multipart files only, verify size/magic/type, and are saved atomically with the domain record. `PropertyHistoryProtection` is restored by schema loading; later migrations reinstall it when needed. Never expose internal maintenance messages in tenant projections.

## Property financial and condition integrity

`PropertyPayments.receipt!` is a locked, manager-authorized/idempotent manual posting operation. `RentEntry` keeps backward-compatible cumulative totals and records every ORM amount-paid delta as an immutable `PropertyPaymentEvent`; unattributed legacy/import changes are explicitly labelled and do not invent dates/staff. New manager receipts require actual dates, and cumulative corrections require reasons. The service reconciles ledger totals, rejects excess precision/overpayments and binds all currency/tenancy/property relationships. Never delete payment events to fix a balance. PostgreSQL concurrency fixture cleanup disables only scoped test-table triggers inside an isolated `_test` transaction; no production bypass endpoint exists.

`PropertyCondition` bodies/photos are immutable and use linked follow-ups for corrections/repairs. Tenant source/relationships/release fields are server-bound. `PropertyVisibility` applies the same own-tenancy/release checks to records and their documents. A property-wide record without explicit tenant/lease association is never released to unrelated tenants. Preserve SQL history triggers through migrations and Ruby schema loading.

## Smart Property completed operation

Start with `ruby bin/suite property db:migrate`, then `ruby bin/suite property` on port 3001. The launcher retains a separate development database and product cookie. Main private routes are `/property` (overview), `/property/properties`, `/property/tenants`, `/property/leases`, `/property/maintenance_requests`, `/property/rent_entries` and `/property/conditions`. Tenant routes use `/property/tenant`, `/property/tenant/leases`, `/property/tenant/maintenance_requests`, `/property/tenant/payments` and `/property/tenant/conditions`. Corresponding backend lookups and files enforce the selected explicit grant; changing a URL does not change tenancy.

Known empty legacy Property installations can explicitly restore existing authorized access with `APP_PRODUCT=property ACCOUNT_ID=<known-legacy-account-id> MANAGER_EMAIL=<existing-authorized-email> ruby bin/suite property property:bootstrap_manager`. It checks an existing active legacy owner/admin/manager relationship and audits an explicit Property Manager grant; it does not automatically copy Inventory permissions for other organizations. Review evidence-backed grants backfilled for organizations already containing properties. Do not seed, reset or load schemas into live databases.

The [Property completion register](property_completion_register.md) and [consolidated suite register](suite_completion_register.md) distinguish actual tests/browser/upgrade evidence and remaining production/operator checks. Current historical records use append-only documents/messages/conditions/payment events; financial corrections preserve reasons and before/after values in manager audit history. Production SMTP/HTTPS/storage/backups remain deployment configuration, not extra Property business features.

## Merchant UI presentation scope

[The merchant UI register](merchant_ui_register.md) records the approved prototype and exact mappings. Owner/Admin/Manager and legacy merchant layouts use a conditional workspace branch in `layouts/application`; customer/guest and employee branches retain their existing mechanisms. `MerchantWorkspaceHelper` supplies only navigation/tab/page presentation. Contacts is a scoped GET over existing supplier/order-customer records guarded by `manage_orders`, not new contact CRUD.

Products/inventory/transaction lists paginate 25 records with whitelisted read filters/sorts; mutation endpoints and services are unchanged. Inventory publication filters and dots use `Product.publicly_listed`. POS's merchant-only Stimulus controller selects the existing single-product form and previews totals; the server still decides price/stock through `StockPosting`. Product duplication has a separate referenced form to preserve CSRF without nested forms. Dashboard metric definitions are documented in the register. No schema/migration is required. Run `spec/requests/merchant_workspace_ui_spec.rb` plus full suites and the manual visual walkthrough.

## Authorized Inventory business extension after d1747e6

Run `RAILS_ENV=development ruby bin/rails db:migrate` against each intended installation using its established `DATABASE_URL`; do not reseed existing records. Four additive migrations introduce explicit supplier-contact ownership/product links, independent merchant customers, grouped POS receipts, expense versions and partial purchase receipts. No Patient/Property domain migration or new dependency was added. The existing local `db/schema.rb` column-order changes were intentionally retained outside these commits.

`StoreSalePosting` binds the actor/business/location/contact, locks the business and sorted products, validates all lines, and invokes the existing `StockPosting.sell!` in one transaction. `SalesTransaction` remains each historical line; `StoreSale` is its transaction header. Count headers plus legacy rows with `store_sale_id: nil`, never both headers and their children. Receipt fields retain price/name/SKU and customer snapshots. Submission fingerprints reject changed retry content.

`Supplier.owner_account_id` denotes a private procurement contact, not a storefront. Existing `Product.supplier_id` and `MerchantProfile` ownership are unchanged. `SupplierProduct` links existing products to explicitly owned vendors. Exclude private contacts from public supplier discovery and historical account backfill. `MerchantCustomer.platform_user_id` is an optional explicit association to an existing order identity, not an account permission grant.

`BusinessExpense` stores current corrected values with optimistic locking, a required correction reason and immutable `BusinessExpenseRevision` snapshots. A recording actor is server-bound. `PurchaseOrderReceiving` locks the order and products, checks remaining quantities, creates immutable receipts/lines, and posts agreed purchase costs through `StockPosting.purchase_receipt!`. Supply-link changes do not invalidate an already ordered purchase agreement. Preserve established supplier-authorized reads of legacy `account_id: nil` purchases and the existing scoped back-office receiving workflow; never infer stock ownership. Completed orders/receipts do not create ordinary expense entries.

`MerchantHistoryProtection` installs SQLite/PostgreSQL update/delete guards for completed sale headers/lines, expense versions and purchase receipts/lines; the schema dumper reinstalls these after schema loading. Retain these guards in future table rebuilds. Relevant tests: `merchant_contact_management_spec`, `merchant_multi_sales_spec`, `store_sale_posting_spec`, `merchant_expenses_spec`, `merchant_partial_procurement_spec`, existing `purchase_order_restoration_spec`, and PostgreSQL-only `merchant_business_concurrency_spec`. Full adapter suites retain the required stock-entry/transfer/reservation and other-application coverage.

## Patient workspace and direct grids

The authorized simplification after `b57911e` adds Patient-only views/routes/services and reuses existing models. No migration is required. Staff chart routes are GET/POST `/patient/patients/:patient_id/chart/:section`; GET `/patient/profile` groups existing administration tools. Patient-owned GET `/patient/portal/record/:section` and `/patient/portal/profile` use the exact existing `PatientAccess`, never a staff membership. `ClinicMembership` explicitly adds `vital_signs` only to the clinic Administrator role; all other clinical permission boundaries remain.

`PatientFlowsheet.record` validates the active role, allowed catalog types, date/time and all entered observations in one patient-lock transaction. Blank cells are omitted. It reuses normalization, original units, immutable clinical rows and existing audit logs for batch retry fingerprints/IDs. `flowsheet_note` is a provider-only text catalog type for notes-only recording; no new table is involved. `collection_context` distinguishes the grid section for such notes. Existing correction/review/release services remain authoritative. Contextual forms post unchanged patient identity and preserve chart routing; legacy POST interfaces remain supported, while non-correction observation-new links open the grid.

`PatientReferenceRange` stores compact JSON in existing `reference_interval`: `l`/`h` bounds, `u` original unit, `s` source and `c=patient_result` source-confirmed applicability. Only explicit source-bound intervals classify values, and the original unit must be supported and match. Existing text remains neutral. A provider must confirm patient/sample/age/sex/context applicability; the application ships no unverified clinical normal ranges. Existing validation bounds are separate from clinical intervals. No new analyte conversions or clinical algorithms were introduced.

Clinical templates keep sticky labels/timestamps inside a paint-contained scroll frame (the inherited block-table scroller must not reappear). Twelve timestamp columns paginate without limiting underlying trends/CSV; numeric sampling remains labelled. Private layouts retain CSP-nonced importmaps, same-origin referrers/no-store and disable Turbo snapshots. The configured request time zone is used (UTC by default; no per-clinic override exists). See [the workspace register](patient_workspace_register.md) for unsupported prototype features and verification. Run `patient_workspace_spec`, `patient_workspace_portal_spec`, `patient_reference_range_spec`, the existing clinical suites and full SQLite/PostgreSQL regressions; preserve the user's unrelated schema changes.

## Property Manager UI contexts

`PropertyPortal::ManagerWorkspaceController` provides read-only `/property/projects`, `/property/projects/:property_id(/:section)` and `/property/projects/:property_id/unit(/:section)` projections plus `/property/profile`. Property IDs always resolve through the active explicit Property account. Allowed sections are fixed; templates render explicit partials. `PropertyWorkspaceHelper` supplies headers, scoped context links, status presentation and documented rent display. Context form parameters preserve navigation only; existing controllers, scoped record lookup, validation, `PropertyPayments`, uploads and history protection still perform writes.

There is no Unit model. A Property is one rental record, and its property/unit tabs share the same identity. Do not infer multi-unit buildings from addresses or names or introduce per-property grants as a UI shortcut. Occupancy stays explicit; payment summaries use filtered RentEntry rent obligations and cumulative paid amounts, excluding deposits. The manager layout is separate from the unchanged tenant branch. Original directory/routes remain available. Run `spec/requests/property_workspace_spec.rb` with existing Property access/lease/maintenance/payment/condition suites and full SQLite/PostgreSQL regressions. See [the register](property_workspace_register.md).

## Frozen-MVP Docker pilot preparation

The approved preparation package is [deploy/pilot](../deploy/pilot/README.md); its [assessment](pilot_deployment_preparation.md) and [readiness gates](production_readiness_checklist.md) supersede archive/example deployment assumptions. The user explicitly requested isolated Docker projects per organization/application. Keep `APP_PRODUCT` and existing domain authorization; never infer container placement or split records automatically. Compose supplies PostgreSQL primary/cache/queue/cable databases, unique project secrets/storage/networks, loopback-only web publication and a separate existing Solid Queue worker. The original Kamal placeholder is not an approved VPS configuration.

`PILOT_DEPLOYMENT=1` opts into fail-closed host/database/secret/storage/mail checks and explicit host-only production cookies. `bin/pilot-entrypoint` reads file-mounted secrets and builds escaped database URLs before Rails boots; it never migrates/seeds. Production supports CACHE_DATABASE_URL, QUEUE_DATABASE_URL and CABLE_DATABASE_URL in addition to DATABASE_URL, ACTIVE_STORAGE_ROOT and environment-driven SMTP/MAIL_FROM/APP_HOST. The empty-only auxiliary initializer refuses any existing schema; primary bootstrap uses the full migration chain. Do not bypass Rails production task protection or use automatic demo seeds. Preserve the pre-existing schema diff and build from reviewed committed clean source. No VPS operation is authorized until the deployment procedure is reviewed and connection authorization supplied.

### Final approved Patient presentation

The approved [Patient portal prototype](https://smart-patient-patient-portal.lightactor64.chatgpt.site), saved version 3 / `d7165c00132600d4393c0528fa38033f22759d3c`, supersedes the earlier simplified reference for presentation. GET `/patient/reports` is server-gated to the active physician or administrator role. Physician scopes are always built from `current_user` and `clinic_account`; submitted account/provider/patient IDs cannot widen them. Patients in the summary must have that actor's recorded appointments or completed consultations; this is explicitly labelled because no permanent patient assignment exists. Current observations retain calculation/review rules and BP timestamp matching. The shared chart header must not resolve `patient_id` on dashboard/report/profile/catalog pages.

Administrator Reports contains appointment operations only. The legacy `/patient/analytics` HTML and CSV whitelist operational/financial metrics server-side and omit clinical totals and provider distributions; `ClinicAnalytics` and billing calculations remain unchanged. Provider reports never use clinic-wide analytics or financials. GET `/patient/portal/notifications` reuses the exact active identity's home updates, without a messaging backend or unread-state simulation. Only verified, released, current calculable lab results reach updates. Existing form routes, immutable record creation, clinical grants, security headers and deployment setup remain authoritative.

Only Provider, Administrator and Patient presentations are offered. Legacy receptionist/triage/billing grants retain their distinct backend limits and explicitly qualified Administrator chooser labels; selecting a view never grants authority. The header opens the existing authorized workspace/identity chooser rather than the prototype's simulated role switch. See [the final interface evidence](patient_workspace_register.md#final-approved-interface--27-december-2026) and run `spec/requests/patient_final_interface_spec.rb` with the existing Patient and full adapter suites.

## Approved website host routing and local interface review

Property and Patient can opt into the approved public website architecture using
`SUITE_ROOT_DOMAIN`, an operator-owned `SUITE_WEBSITES_FILE` JSON allowlist and a
separate `SUITE_PUBLIC_ASSETS_ROOT` directory. These settings are inactive for
Inventory. See the [existing pilot runbook](../deploy/pilot/README.md#approved-public-websites-and-hostnames-optional-propertypatient-overlay)
for the configuration contract, optional Compose overlay and reverse-proxy
requirements; never infer public content or ownership from private records.

The current local evidence uses **copies** of fictional review databases in
`tmp/final-interface-review/data/`, with separate attachments and a pinned
prototype reference. Preserve that directory. No seed/reset is needed. To restart
these review servers from this checkout (ports 3381/3382 only), stop their existing
processes first, then use one terminal per application:

```bash
mise exec ruby@3.4.13 -- ruby bin/review_property_patient property "$PWD/tmp/final-interface-review"
# In a second terminal:
mise exec ruby@3.4.13 -- ruby bin/review_property_patient patient "$PWD/tmp/final-interface-review"
```

The launcher requires the retained configuration, databases and attachment directories
and refuses missing data rather than creating an empty database. It does not migrate,
seed, reset, change credentials or start Inventory. The older `bin/suite property`
and `bin/suite patient` commands still start independent installations on 3001/3002,
using `storage/*_development.sqlite3`; those databases do not contain the fictional
3381/3382 review accounts. An “Invalid email or password” 422 there is not evidence
of a CSRF failure or a redirect from an organization hostname. Use the canonical
organization review URLs rather than old bookmarks. The local HTTP configuration
is development-only; production HTTPS/secure-cookie configuration is unchanged.

This launcher requires the retained task-local fixtures;
it is not a production deployment command. `*.suite.localhost` resolves to loopback
in Chrome without public DNS changes. Open the [review gallery](../tmp/final-interface-review/evidence/index.html)
and the [implementation register](final_interface_register.md) for exact coverage,
URLs and outstanding differences. Do not treat old `79ae084` images as containing
this interface work. The existing production runbook remains authoritative.
