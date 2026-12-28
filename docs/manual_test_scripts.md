# Manual regression walkthroughs

Use an isolated development database, [demo accounts](demo_user_matrix.md) and separate browser sessions. Keep a record of the account, URL, test SKU, booking or order number, expected and actual result. Use disposable products, memberships and bookings. Never experiment on live orders. These are repeatable checks, not a record of tests already run.

## Public discovery and product publication

1. Signed out, visit `/`, `/catalog`, `/services` and `/search`. Open a result and its storefront. Check that internal unit costs and private inventory notes are absent. Opening `/merchant` should require login.
2. As the hardware owner create a uniquely named local product at `/merchant/products`. Set selling price and public price equal. In `/merchant/inventory` set one location to 12. Save, reload and verify 12.
3. Choose **List on marketplace**. Check the signed-out catalog, detail and search. Save the detail URL. Choose **Keep private/local**. Verify the detail is no longer available publicly and the stock count remains 12. Republish for the next walkthrough.

## Purchase and shipment

1. Sign in as the contractor buyer at `/customers/sign_in`. Add the test item twice, verify quantity two, change it to three and check the total.
2. Choose **Checkout** and **Create Draft Order** once. Confirm the new cart is empty and `/customer/orders` contains a pending order with three units. Return to the checkout result with its order ID and choose **Start Manual Payment** once. Expect a pending payment.
3. As the owner, choose **Confirm entire order** in `/merchant/orders`. Verify that the test balance drops from 12 to nine. A payment update alone must leave inventory unchanged.
4. Mark the line packed. Ship one, then update the total shipped to three with test tracking. Check nine remain throughout. Verify customer tracking and mark delivered. On a separate three-unit order, ship one and cancel the remainder. Confirm that two units return to the original sites and the customer sees one shipped and two cancelled.
5. As the buyer open **PDF Receipt**, submit one review and confirm the form disappears. Sign in as a different buyer and verify the first buyer's order is inaccessible.

## Physical stocktaking and adjustment history

1. Start a physical count at a test site with two products at 100 units each. Enter 95 and 100 with a reason, then post. Reopen the count from the list. Confirm variances of −5 and zero, the posting actor and the reason.
2. Check the first product's movement history for the count number and −5 adjustment. Correct the total back to 100 with a reason in Inventory. Check the +5 adjustment and both running balances.
3. Start a fresh count. Change stock in another tab before posting. Confirm the stale sheet cannot change balances. Cancel it and start a new count.

## Pack conversion

In product edit save a carton of 24 with base unit Bottle. Use that saved pack for a receipt of two cartons. In Edge on 23 December 2026 the balance rose from 20 to 68 and history showed +48 with the named pack. The saved unit tests in `merchant_stock_entries_spec.rb` also verify a later multiplier of 12 leaves the earlier receipt unchanged.

To check movement history, set the test product's unit cost to USD 12.50 before receiving. Change it to USD 75.00 before issuing. With catalog and inventory access, verify that the receipt still shows USD 12.50, the issue shows USD 75.00 and both identify the posting user. As a viewer verify the two quantity changes are visible and both costs are hidden.

Receive two packs of 24 at an empty site. Verify 48 on hand and **2 packs × 24** in movement history. Issue one pack of 24 and confirm 24 remain. Reopen the entry form and confirm the size defaults to one.

## Hold expiration

Reserve five of 20 units with an expiry a few minutes ahead in UTC. Check 20 current, five reserved and 15 available. After the worker runs, check 20 current and 20 available. Under **Movement history → Released holds**, verify “Expired”. Repeat with a manual release reason before the deadline. Confirm that a late expiry job preserves that reason.

### Verification record for I09–I16

Edge checks on an isolated SQLite shop on 22 December 2026 covered the following cases. The latest local suites through `5d87be8` passed 399 SQLite examples and 400 PostgreSQL examples. The additional PostgreSQL example in `spec/services/stock_reservation_concurrency_spec.rb` confirmed that only one of two connections could reserve the last five units.

| IDs | Expected and observed results |
|---|---|
| I09, I10, I13 | Received 100, transferred 20 and issued five. Balances were 75 and 20. A missing issue reason left both balances unchanged. |
| I11, I14 | A count of 95 against 100 posted −5. The second line was unchanged. A later stale sheet was rejected and cancelled. A blank correction reason was rejected. |
| I12 | Both transfer legs reconciled. A two-pack receipt retained USD 12.50 after the product cost changed to USD 75.00. The next issue recorded USD 75.00. |
| I15 | With 99 physical units and 90 held, nine available triggered a warning at ten. Release cleared it. |
| I16 | A five-unit timed hold reduced 20 available to 15. Running the scheduled job manually after expiry restored 20. The history showed the expiry and a separate manual cancellation. Production worker delivery remains a release check. |

The D05 workflow in `4c12dfe` also passed a two-line order check. Both balances went from 99 to 94 on confirmation. Shipping two and cancelling three restored the affected line to 97. The buyer saw two shipped and three cancelled. This covers part of I44 and I46.

## Merchant transfers

1. Use a test shop with two assigned locations and a product with zero stock. In **Receive or issue stock**, receive 100 units at the depot. Use **Reserve stock** to hold five for collection. Check 100 current, five reserved and 95 available.
2. Open **Transfer stock** at the depot and transfer 20 units to the counter. Verify 80 and 20 on hand, with 75 available at the depot.
3. Try transferring 76 more. Check that both balances stay unchanged. Select **Issue stock** and try issuing five from the depot without a reason. Check the rejection, then issue five with a reason. Confirm 75 and 20 remain.
4. Sign in as a viewer and check that the entry and transfer controls are absent. Open **Movement history** at each site. Confirm the depot receipt shows 0 → 100, the transfer shows 100 → 80, the issue shows 80 → 75 and the counter transfer shows 0 → 20.

5. Return as the owner. Release the collection hold. Confirm the depot still has 75 on hand and now has 75 available.

## Currency checks

Register a new KES merchant, create a site and list an item at 1,234.56. Check out two units as a buyer. Verify KES 2,469.12 on both the order and PDF. With an additional USD order, verify separate totals and currency-specific CSV rows under customer analytics. Use `spec/requests/merchant_currency_spec.rb` to check rejected currency changes and inventory totals.

## Services and notifications

1. As a customer request a public service with a future date and duration. Record the booking number. Check `/customer/service_bookings`.
2. As the matching provider use `/merchant/service_bookings` to accept, schedule and download **Estimate PDF**. Verify the buyer sees the new state and notification. Mark the alert read and refresh.
3. Advance to in progress and completed. Check cancellation is unavailable. Request another booking and cancel it as the buyer. Verify the provider sees cancellation.
4. With a pre-existing conversation, reply as one participant and open as the other. Verify unread state changes. Record an unavailable fixture as skipped if the inbox is empty.

## Permissions and governance

1. As an individual merchant verify enterprise settings and members are denied. As the hardware owner add an existing disposable user without another merchant membership. Verify employee defaults, change role, disable and re-enable. Confirm the last active owner/admin cannot be removed.
2. As a viewer check read access to orders and stock. Confirm the count field and listing action buttons are absent. Check direct request denials and unchanged records with `merchant_access_control_spec.rb`. Report any unexpected write separately.
3. As assigned inventory staff verify stock scope. As an admin check `/admin/users` and `/admin/analytics`. A regional manager may access these but should be denied `/admin/moderation` and `/admin/reports`.
4. On disposable records, change report status and verify it persists. Use **Hide** on a test product and verify guest discovery again. Test suspension only with an isolated shop. Record whether its direct storefront remains reachable.

## Automated companion checks

Use the isolated test shell from the [developer manual](developer_guide.md#verify-and-maintain). Use requests to check signed callbacks, duplicate events, provider configuration, unauthorized record access and controller-only actions.

```sh
bundle exec rspec spec/requests/payments_spec.rb spec/requests/cart_and_checkout_spec.rb
bundle exec rspec spec/requests/merchant_access_control_spec.rb spec/requests/admin_moderation_spec.rb
bundle exec rspec spec/requests/service_bookings_spec.rb spec/requests/notifications_spec.rb
```

## Ten-module baseline walkthrough

Use independent local installations from the developer manual and synthetic data. These steps are browser checks, distinct from the request regression suite in `basic_suite_spec.rb` and `basic_sales_spec.rb`.

1. Open each app's root and product-specific sign-in page. Register an owner, log out, log back in and check the correct workspace. Check the company page links. Confirm accounts do not carry across independent apps.
2. Inventory: create a product, receive five units, sell two and verify three remain. Retry the original sale submission and confirm no extra deduction. Attempt to sell four and verify rejection. Recheck existing count, transfer and movement screens.
3. Property: create a property and tenant, then enter 500 due/200 paid for a month. Check 300 remaining, edit paid to 500 and check zero. Try the same month again and reject 501 paid. Open the same rent form in two tabs; after saving one, submitting the older form must show a conflict and preserve the newer value.
4. Patient: create a synthetic patient, schedule an appointment, reschedule, then cancel it. Save a consultation and confirm patient, author, timestamp and notes. Verify there are no consultation edit/delete controls.
5. Try a second account and a viewer. Verify private patient, consultation, tenancy and rent records are inaccessible, including direct edit URLs. Confirm denied writes leave records unchanged. Check labels, keyboard traversal, validation messages and navigation at a narrow viewport.

Verification on 24 December 2026: headless Chrome at 390px completed independent signup, Inventory product creation with generated SKU, five received/two sold, Property property/tenant creation with 500 due/200 paid and 300 balance, and Patient registration/appointment/consultation. Screenshots were inspected locally. Full keyboard traversal, two-tab browser conflicts, live DNS/TLS and production deployment were not exercised; request specs separately cover stale forms and denied access.


## Smart Patient initial MVP walkthrough

Use an isolated clinic database and entirely fictional people. Browser checks are separate from request specs.

1. Open `/apps/patient`, then `/patient/sign_in`. Sign in as an active clinic owner/admin/manager. Open the clinic dashboard and confirm organization identity and sidebar links.
2. Register a fictional patient with a birth date. Copy the generated identifier, search for it and open the profile. Try the same name/birth date again and confirm the duplicate error. Open two edit forms, save one and verify the stale second form cannot overwrite it.
3. From the profile schedule an appointment and record a consultation. Confirm patient preselection, practitioner, time and authored notes. Reschedule/cancel the appointment. Check that the profile retrieves both histories.
4. Record height 200 cm, weight 100 kg on an earlier date and weight 90 kg later. Confirm BMI 22.5, weight change −10 kg and percentage −10%. Record systolic 120 and diastolic 75 mmHg with exactly matching observation times; expect mean arterial pressure 90 and pulse pressure 45 mmHg. Missing components must display Unavailable. Use past times in the displayed clinic timezone.
5. Record HbA1c 7% then 6.5%, fasting glucose 100 mg/dL and random glucose 140 mg/dL. Expect HbA1c change −0.5 percentage points and mean glucose 120 mg/dL. Record a lifestyle report. Try `NaN`, an incompatible unit, blank source and a future observation; verify errors and no saved row.
6. Correct the later weight with a reason. Check the previous value remains in history with staff/time/reason and is excluded from latest values/calculations. Correct the correction and confirm a complete linked chain. Verify date/type filters, trend axis labels, comparisons and CSV history (including originals and correction references).
7. At desktop and 390px mobile widths, navigate using the keyboard, inspect labels/errors/empty states and scroll wide history tables. Sign out and back in. Restart the Rails server with the same database; retrieve the patient, appointment, encounter and observations again.
8. Test a viewer, an inactive membership and a second organization. Direct profile/history/export requests and submitted foreign patient/correction identifiers must not disclose or change records. Signed-out requests must lead to patient sign-in.

Actual browser and automated outcomes are maintained in [the patient completion register](patient_mvp_register.md). A successful walkthrough does not establish clinical validation or prototype visual fidelity.

## Smart Inventory restoration gate

Use a disposable Inventory database with fictional public goods and an active merchant organization. Keep at least one private product for negative checks. Exercise each of visitor, customer, employee, manager and owner at **390px**, **768px** and **1440px**; inspect screenshots, header wrapping, controls, form labels, keyboard focus, empty states and browser errors.

1. Start with `APP_PRODUCT=inventory` using `bin/suite inventory`. Open `/` signed out: marketplace, search, categories, merchant selection, price sorting, storefronts, product details/images/prices and availability must work. Private/local/archived products and unpublished merchant metadata must remain absent. Paused/withdrawn sellers must not be discoverable.
2. Sign in through the customer path. Confirm shopping navigation remains active even for a multi-role customer. Add goods, adjust quantities, add/remove another line, submit and retrieve the order confirmation/history/status. Invalid quantities or known shortages must not create an order. Update a name; an email change must require the current password.
3. Sign in as an employee: verify Daily operations and authorized stock/order lookup; directly request catalog edits, procurement, team management and analytics CSV and confirm denial without writes. Sign in as a manager: confirm operational tools and team-management denial. Sign in as owner: verify business/team access. Use Workspaces to switch explicitly; verify the selected organization stays scoped and revocation is enforced.
4. On the same persisted customer order, confirm as manager, pack and ship. Verify stock deducts once at confirmation, not at checkout or again at shipment. Review shipment status as the customer. Existing automated tests cover cancellation reversals, partial shipments, retries and concurrent last-unit claims.
5. Create a purchase with agreed decimal costs, mark ordered, receive at the selected owned location and retry the receive request. Verify exactly one receipt, atomic rollback after a failing line, price snapshots, retained history and foreign-location/supplier/product denial. Verify legacy back-office procurement with unowned historical stock. Record a manual sale, review `/sales`, print its detail and view `/forecasting` stored history/empty state.
6. Stop and restart Inventory with the same database. Reauthenticate and retrieve the order/status/price, purchase receipt, stock/movements, customer account and sales history again. In an Inventory deployment, private Patient and Property routes must return 404, including submitted writes. Do not use a mixed maintenance deployment as evidence of isolated product authorization.

The [Inventory completion register](inventory_completion_register.md) distinguishes actual automated/browser evidence and remaining limits. No real payment, production dataset, new forecast engine or destructive database reset is needed for this walkthrough.

## Completed Patient workstream walkthrough

Use a new fictional database, not production/development records. Start the Patient instance with `APP_PRODUCT=patient` and persistent local storage. The initial MVP walkthrough's merchant-role gate and 100-row chart limitation are superseded.

1. Invite separate Physician, Receptionist, Triage, Billing and Administrator users. A PatientAccess identity is independent of staff membership. Existing account invitations must confirm the existing password and cannot replace it; new accounts choose a password. Check activation/recovery expiry, replay and revocation.
2. Register a fictional patient through Reception, inspect duplicate warnings and create/activate portal access. Request an appointment through the portal. Reception schedules and assigns a physician on that same appointment, checks in and records complaint; Triage records intake/vitals and readiness.
3. Physician completes the linked encounter, records original/normalized measurements, appends a correction, verifies and releases results. Check complete history/date/type filtering, traceability, sampled/total chart labels and full CSV. Reception must receive 403 on observations and Triage on consultations; administrative access alone must also be denied encounters.
4. Create a treatment plan with goal/task, medication record and documented supply; change a material field with a reason and inspect immutable versions. Changing a goal/task invalidates the parent plan release. Release current plan/medication versions; verify patient instructions but no internal notes in the portal. Submit feedback/adherence/side effects/measurements and review as Physician.
5. Billing creates a draft invoice, adds a catalog snapshot/custom charge, issues it and records partial payment. Check balance, refund/credit/reversal history, duplicate retries, currency separation, statements/CSV and print. No online collection is present. Patient can see only own issued statements. Administrator opens real reporting/filters/definitions and unavailable metrics.
6. Verify all six experiences at 390/768/1440px and large desktop. Toggle mobile navigation with keyboard, inspect screenshots/tables/forms and check browser runtime/CSP errors. Print uses the existing Stimulus controller; CSP scripts require nonces.
7. Restart the actual application process with the same database, sign in again and retrieve patient, appointment, consultation, measurements/corrections/reviews, plan/goals/tasks/feedback, medication and invoice/payment/balance. Verify other-organization/patient IDs, exports and mismatched product private routes are denied independently of navigation.

## Smart Property Manager and Tenant walkthrough

Use an isolated fictional database and separate product process. The original generic merchant-role Property walkthrough is historical; explicit Property roles supersede it.

1. Register a Property Manager workspace at `/property/sign_up`, without Inventory or clinical memberships. Add a property/unit, responsible contact and occupancy status, then a tenant with contacts/move dates. Archive an inactive property without deleting its records. Verify other accounts cannot retrieve or modify those records.
2. From the tenant profile create an invitation, verify identity/email and share the expiring link privately. New accounts choose a password; existing accounts confirm their current password. Test resend before activation, expiry/replay, recovery and revocation. Multiple authorized manager/tenancy contexts require explicit selection; revocation never silently selects another role.
3. Create a lease for one or multiple tenants of the same property; enter dates/rent/deposit/due day and upload an existing fictional PDF. Verify the real form uses multipart encoding, add a document without replacing earlier ones, release and view/download it as the assigned tenant. Direct public blob/proxy/disk URLs must remain denied, including known signed URLs. Record a linked renewal; retain original finalized dates/tenant associations.
4. Tenant submits maintenance with a photograph and message. Manager reviews/assigns/statuses/resolves, records a public reply and internal note/message. Tenant sees only their own request/status/public messages and attachments. No contractor marketplace or external messaging service is needed.
5. Record 500 due/200 received with actual receipt date/method/reference and verify 300 outstanding. Append a manual receipt and retry the same token; correct an erroneous cumulative total with a documented reason/date and inspect signed history. Reject overpayment, wrong tenancy/lease/currency and stale forms. Rent and security deposits are separate charge types; unknown legacy receipt dates remain unavailable. There is no online collection or automatic late fee.
6. Record move-in condition and a fictional image, then a periodic/move-out/damage/repair follow-up. Preserve original values/photos and link corrections; release only to the associated tenant or lease. Tenant can submit their own damage/condition report but cannot expose or modify manager/other tenancy records. No liability, legal finding or deposit deduction is calculated.
7. Walk both roles through overview, property/contact, lease, maintenance, payments and conditions at 390/768/1440px. Inspect screenshots, table scrolling, expanded audit history, errors, keyboard focus and actual print actions. Check private fields are absent, not merely hidden.
8. Restart the actual server with the same database and attachment storage; reauthenticate and retrieve tenant contacts, lease bytes, maintenance resolution, payment balance/history and condition photos. Run full SQLite/PostgreSQL, fresh migration, schema loading and committed-baseline upgrade checks. Smoke-test Inventory public/customer images/discovery and Patient clinical tracking/export after shared User/Active Storage changes.

## Simplified merchant Owner/Manager interface

1. Sign in as Owner and Manager through merchant and generic sign-in; verify business selection when required. Verify customer sign-in stays shopping and employee writes remain denied.
2. At 390/768/1440px compare the six-entry sidebar/scrollable mobile navigation, tabs, colors, tables and forms with the approved merchant reference. Dashboard has exactly three cards and low-stock/pending/activity tables; no Add Product/View Orders shortcuts.
3. Products: search/filter/sort, next/previous, Add/Edit, expand CSV/bulk actions and duplicate a fictional product. Check no Marketplace column and no nested forms. Inventory: default All, Published, Local only; compare dots with signed-out product visibility. Expand stock management and retain the prior stock/hold/transfer/receipt tests.
4. POS: select a product by category, change quantity/location, verify displayed total, submit once and inspect completed history/View receipt and stock movement. Try an oversell; no invalid balance. No edit/delete of a completed sale. Each existing sale contains one product.
5. Transactions: read completed sales, Store orders (procurement), Customer orders and their original authorized actions. Expenses remains disabled. Contacts only shows the selected business's suppliers/order customers; employee and unrelated businesses cannot obtain extra access.
6. Messages: open an existing participant thread and read notifications. Profile opens the existing company form, with seven permission-aware tabs/options; Team remains Owner-only where required. Sign out. Public marketplace, customer navigation and Patient/Property regression workflows must remain unchanged.

## Essential merchant business acceptance (after d1747e6)

Use fictional records and an isolated database; sign in as an authorized Owner or Manager. Repeat representative pages at 390, 768 and 1440px. Keep the approved sidebar/tab structure. Help/Contact us remain deferred.

| Workflow | Manual checks |
|---|---|
| Suppliers | Contacts → Suppliers → Add supplier. Enter contact details/categories/notes and select existing supplied products. Save, retrieve, edit, search/sort/filter. Archive a disposable contact, retrieve it with Archived, and verify linked purchase history remains. Public storefront/catalog must not expose private supplier contacts. |
| Customers | Contacts → Customers → Add customer. Save contact details; optionally choose an existing order customer. Edit local contact details and verify the platform account is unchanged. Search/filter/archive a disposable contact. Walk-in POS must work with no contact selected. |
| Procurement | Create a Store order with two supplied products and an owned receiving location. Record stock before saving/ordering; it must not change. Receive one unit per line, verify partial status and stock movements, then receive the remainder. Check agreed cost snapshots and history. Attempt an excessive receipt and replay a prior request: neither may add stock. Cancel another unreceived order: stock stays unchanged. |
| POS | Search starts collapsed. Expand and search a name/SKU/barcode. Add two stocked products, increase/decrease quantities, remove and re-add one, choose a location and optional contact. Confirm displayed line/overall totals. Complete once: one receipt/reference, one Completed sales row and one dashboard transaction; stock decreases by each actual quantity. Test insufficient stock and duplicate submission with disposable requests; no partial/duplicate deduction. No completed-sale edit/delete action exists. |
| Expenses | Record a positive two-decimal expense; retrieve, filter date/category/search and check period total. Correct it with a reason, expand Correction history and verify both amounts and recording staff. Invalid/zero/negative amounts fail. Replayed creation must not duplicate the expense. No stock movement or automatic procurement expense appears. |
| Permissions | Repeat authorized pages/actions as Manager. Employee/customer and another organization must not read/write these private contacts, receipts or expenses. Public shopping, customer ordering and existing Patient/Property roles retain their own access. |
| Persistence | Record identifiers, stock balances and totals; stop/restart only the intended local application using the same database. Sign in anew and retrieve contacts, receipt lines, stock, expense corrections and purchase receipt history. |

Actual automated and Chrome results, limitations and milestone commits are recorded in [the business workflow register](business_workflows_register.md). Ignored local browser artifacts are evidence, not fixtures or source-controlled customer data.

## Simplified Patient chart acceptance

Use the dedicated fictional Patient database and separate real Provider, clinic Administrator and Patient logins. Do not use the prototype's simulated role selector as authentication. Compare the approved reference with actual 390/768/1440px rendering.

| Workflow | Manual checks |
|---|---|
| Provider shell | Exactly Dashboard/Patients/Appointments/Reports/Profile. Open one patient; identity, DOB/age, truthful missing sex/allergy state and seven horizontal tabs remain consistent. Existing notes/plans, MAR reconciliation and visits open within that patient. |
| Administrator | Register/edit a fictional patient, book and check in an appointment, save a basic vital. Only information/flowsheets/visits tabs appear. Notes, labs, prescriptions, release and MAR routes must return denial. Reception without triage permission cannot record observations. |
| Direct recording | Record one weight, then a timestamp-matched BP pair and another vital. Blank rows are not saved. Provider notes-only recording works; empty saves fail. Cancel discards input. Retry the identical submitted token without duplicating records; a changed retry is rejected. |
| History/trends | Newest timestamp first, labels sticky on horizontal scroll and date headers sticky vertically. Date filters and older-column paging retain complete access. Label clicks show numeric charts or qualitative chronology in the same chart; missing values stay absent. Full CSV and correction history remain available. |
| References/results | Enter a fictional source-confirmed interval for a selected lab/vital. Verify high red/up, low red/down, normal text within, and neutral unavailable/legacy/incompatible intervals. Source confirmation is patient/sample/context-specific. Observe entry/verification time separately from sample/observation time. |
| Existing care | Complete and amend a fictional consultation: original/reason remain. Reconcile a medication with its change reason/version history, without fabricating administration events. Review/verify and explicitly release one result; portal shows only that released result. |
| Patient | Home/My record/Appointments/Messages & notifications/Profile, with six own-record tabs. Verify only own released records, own labelled reports, released medication/plan versions, summaries and education. A different patient ID must not change identity. Unreleased notes, other patients and internal financial notes remain hidden. |
| Persistence | Record identifiers and exact values, restart only the Patient process using the same database, sign in anew and retrieve observations, source flags, amended notes, reconciliation history and appointment statuses. |

Unsupported prototype fields/modules and actual results are documented in [the Patient workspace register](patient_workspace_register.md). No production deployment or external health/payment integration is part of this work.

## Contextual Property Manager workspace

Use fictional data and an explicitly authorized Property Manager, another organization's manager and a Tenant. Never reset a working database to prepare this walkthrough.

1. Sign in as Manager; confirm Properties (or explicit authorized workspace selection), only Properties/Profile primary navigation, three accurate summary cards, search, labelled archived records and Add Property. Compare 390/768/1440px rendering with the approved prototype structure.
2. Open a card; confirm property identity, four tabs, current-period outstanding rent and immediately visible submitted requests. Edit property details and return to its profile. Verify another organization's IDs and forged context parameters return 404.
3. Open Units; test All/Occupied/Vacant and unit/tenant search. Unknown occupancy must not match Vacant. Open Unit and confirm its five tabs, parent breadcrumb and same existing property identity. This installation has one rental record per Property; independent Add Unit is unsupported.
4. Open a tenant's name; review current/history contact details, edit permitted fields and save back to the unit. Add another fictional tenant using the scoped form. Preserve legacy co-tenant lease links and historical move-out/status information.
5. Open Lease; create an existing-style lease with an uploaded fictional PDF, view/download through the private document route, review/edit supported fields, open linked renewal and use existing termination/status controls. Finalized dates/documents must remain retained. Foreign tenants must not download the file.
6. Record a condition with a synthetic photo; review it and append a correction/repair follow-up with a reason. Confirm the original and file remain intact. Tenant release remains explicit and tied to tenancy/lease authorization.
7. Create maintenance from the unit. Confirm the same request ID appears in the property log and profile's New section. Filter/search, add communication, advance existing statuses, record resolution notes and inspect manager-only status/work history. Tenant views must exclude private notes/messages/audit details.
8. Open Payments; choose an obligation period, review tenant/unit rent and separate deposit rows. Record an obligation through the existing form, then a partial manual receipt. Confirm balances at property and unit levels agree; exact retries must not add a second receipt. Open/print existing history. No online collection or automatic charges occur.
9. Open Profile, inspect identity/organization, workspace/recovery links and existing manager invitation controls; preserve last-manager protection. Sign out. Sign in as Tenant and verify the unchanged own-tenancy interface, released files/history and denied manager routes.
10. Restart only the test preview against the same isolated database, sign in afresh, retrieve records/files and confirm exact balances/history. Run full SQLite/PostgreSQL suites to cover Inventory and Patient regressions. Record browser observations separately from automated results.

## Final approved Patient interface

Use the [version 3 prototype](https://smart-patient-patient-portal.lightactor64.chatgpt.site) and fictional records. Compare Provider, Administrator and Patient at desktop (1440px) and mobile (390px), including horizontal navigation, keyboard focus, tables, blank/error states and forms.

1. Provider: dashboard has today's own schedule and review queue, without appointment metric cards. Reports has Today/All dates counts, status table and My patients. Try another provider/account/patient ID in the query: neither totals, rows nor chart header may change. A patient shared with another provider must show only this provider's completed consultation total. BP components at different times must display Unavailable. Use View chart, append a partial flowsheet entry and verify originals, source-range flags and history remain intact.
2. Administrator: dashboard shows today's clinic schedule without metrics. Reports shows clinic appointment activity and no clinical measurement/patient performance table. Check Profile's legacy administrative analytics and CSV for absence of observation, consultation, treatment-plan and documentation-task totals or provider comparisons. Cancel a vital-sign entry; no row may be created. Results, notes and medication URLs remain forbidden.
3. Patient: Home shows five shortcuts and Your updates. Schedule appointment opens the existing request form; a successful request returns Requested and appears in updates. Manage visits, Medications and Test results open existing own-record views. Messages opens an honest unavailable-messaging notice with real own updates. Never show fabricated reminders, unread indicators or draft/unverified/unreleased staff results. Changing `patient_id` cannot select another identity. Profile retains statements and the real identity chooser.
4. Confirm forms have labels, errors and valid nesting. Scroll the mobile flowsheet in both directions; labels/timestamps remain sticky. Navigate all chart tabs and all six own-record tabs. Retain complete CSV, reference provenance and correction history. Restart the same fictional Patient database/process, sign in again and retrieve the same records and statuses.

Record browser observations separately from request tests in [the Patient workspace register](patient_workspace_register.md#final-approved-interface--27-december-2026). Deployment preparation stays unchanged.

### Compact clinical spreadsheet acceptance

On a fictional chart with fourteen dates and several observations at each date, confirm the first page shows twelve distinct timestamp columns and Older columns shows the remaining two. Repeat using verified, explicitly released observations in the own-patient portal. Inspect source history and confirm timestamps/values were not rewritten.

Record one value with other rows blank; verify a read-only saved column and no zero substitutions. Reject an entirely empty recording form, cancel an unsaved entry and retry the exact token without duplicating history. Open the ⋯ unit/source dialog, cancel it, then apply a supported alternate unit and a documented confirmed sample interval. Confirm the high/low arrow uses the individual result’s validated interval. Check numerical-label trends, sticky labels/header, horizontal grid scrolling and keyboard dialog focus at 1440×900, 768×1024 and 390×844. Time-zone rendering must retain the same stored UTC instant. No Intake & Output category or imaging repository is implemented.

Responsive regression: on a short Inventory sales/contact page at tablet/mobile width, the horizontal navigation must retain its natural height rather than sharing unused grid height. On Patient administrative analytics at 768×1024, unavailable metrics must fit their cards without horizontal page overflow. Preserve the existing desktop navigation and report scope.

At phone width, retained Inventory back-office pages must place their existing navigation above full-width content. Patient directory/appointment/medication tables must scroll within their existing container while retaining readable cell widths, rather than breaking names into one-character columns. Check the original desktop layout and print output after these responsive corrections.

### Property and Patient professional presentation — 28 December 2026

Inventory is excluded. In both apps check Profile → Help and FAQ, scoped multiple-workspace options and single-workspace direct entry. Confirm EAT/Nairobi labels, UTC persistence and midnight filtering without changing historical timestamps.

For Property open a card Actions → Edit property, then Units → Open unit → tenant name. Both tenant-name and Open tenant links must open `/property/tenants/:id`, never `/property/tenant.ID`. Verify property/unit maintenance and payments remain the same scoped records. Create a rent obligation, use Add payment for a partial receipt and confirm the balance/history after refresh. Check manager and tenant profiles and residential home at all three viewports. No multi-unit building relationship exists.

For Patient check provider dashboard/reception, administrator default Appointments/Reception, registration/check-in, menus, encounter-based My patients versus the broader directory, clinical catalog, separate observation/result forms, empty refusal/Cancel, original ranges/abnormal arrows, local timestamps, numerical trends, Current/Previous medications and Ongoing/Scheduled/Completed visits. Patient Home must keep five shortcuts and Your updates; released results and identity isolation stay enforced. Existing role grants remain unchanged.
