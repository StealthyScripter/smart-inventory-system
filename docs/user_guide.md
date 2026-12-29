# Marketplace and inventory user manual

Use a current browser. Paths below start at your site's address. For example, on the local demo open [the catalog](http://localhost:3000/catalog). Use the path directly if a link is missing from your menu. Access depends on the signed-in user and, for merchant work, the shop membership.

## Choose where to start

| I want to | First visit | Returning user |
|---|---|---|
| Browse without signing in | `/`, `/catalog`, `/services` or `/search` | Open any public result |
| Buy or book | `/customers/sign_up` | `/customers/sign_in`, then `/customer/profile` |
| Sell goods or offer services | `/merchants/sign_up` | `/merchants/sign_in`, then `/merchant` or `/merchant/profile` |
| Work for an existing shop | Ask the shop owner to add your existing email | `/merchants/sign_in` |
| Manage internal inventory or platform users | Ask your administrator for a role and location | `/login`, then `/dashboard` or `/admin/users` |

Enter your name, email and a password of at least six characters and confirm it when registering. Use a unique password. Select **Individual** for a one-person shop or **Enterprise** for a team. Choose **US dollar (USD)** or **Kenyan shilling (KES)** as your shop currency when registering. The selection is permanent for that shop. Existing shops use USD. A new shop starts in draft. Signing in through a different page does not change your role. Log out before switching users on a shared device. For local practice only, see the [demo accounts](demo_user_matrix.md).

### Switch shops

If you belong to multiple active shops, sign in at `/merchants/sign_in` and choose **Open shop** next to the correct account name, number and role. Use **Switch shop** on `/merchant` or open `/merchant/accounts` to change it. The selection applies to all tabs in this browser session. Finish or discard edits first and reload older tabs. A single eligible shop opens automatically on a fresh login. If access changes, choose an available shop or ask its owner to restore your membership.

## Find goods and services

Use `/search` for a phrase, merchant or service category. In `/catalog`, choose a category, supplier and sort order, then **Apply**. Clear the filters by opening `/catalog` again. Open a result for details. **View merchant** opens the supplier's storefront. Use `/services` for work you want to book. Service requests have their own history and do not go in the shopping cart.

## Place and follow a product order

1. Sign in as a customer, open a product, enter the quantity and choose **Add to cart**. Adding the same item again increases its quantity.
2. At `/cart` enter the desired total and select **Update**, or use **Remove** to delete a line. The minimum quantity is one. Finish or clear your cart before buying from another shop. The cart uses the current sale price, then public price, then the product selling price. Prices and currency are recorded when you submit the order. The dollar symbol means USD. Kenyan shillings display as KES. The app never converts between currencies. Reports show separate totals. Remove any withdrawn products before checking out.
3. Select **Checkout**, check the total and choose **Create Draft Order** once. Despite the label, this submits a **pending order**. The checkout screen now shows a fresh cart and may display zero. Check `/customer/orders` before placing another order.
4. On that checkout screen, **Start Manual Payment** creates a pending payment record. This is a test/manual workflow. It does not charge a card or confirm payment. If the button is gone or payment is uncertain, give the operator your order number before trying again. Never send card details by message.
5. Open the order under `/customer/orders` for individual item progress, tracking and **PDF Receipt**. Items can ship separately. A receipt alone does not establish payment. There is no customer order cancellation or refund control here. Contact the merchant about changes.
6. After an item is delivered, open its order and use **Submit Review** with a rating from 1 to 5. You can include comments and photos. Only one review per purchased item is allowed. The form disappears after submission.

## Request a service

Open an offering, check the starting price and provider, enter the proposed date, time, duration in 30-minute steps and any notes, then choose **Request booking**. Check `/customer/service_bookings` for the booking number and agreed schedule. A request awaits the provider's response. Use the cancellation control while offered, then verify the cancelled status. Completed and cancelled jobs are final. To change a time, coordinate with the provider before making another request.

## Messages, alerts and activity

- Open `/customer/conversations` or `/merchant/conversations`. Open an existing thread to read it, enter a reply and send. Opening the thread marks incoming messages read. If no thread exists, use the shop's published contact details. The inbox has no general new-thread workflow.
- Go to `/notifications` and choose **Mark Read** on an alert. Check the underlying order or booking for its latest state even if email has not arrived.
- Review activity at `/customer/analytics` or `/merchant/analytics`. Append `.csv` to the path for a spreadsheet download. Check which account you are signed into before sharing an export.

## Run a merchant shop

### Set up and publish a product

1. On `/merchant` select **Shop** beside the supplier name. Review the profile, contact information and media. Choose **Shop Status** and **Update Shop**. Treat storefront details as public. To withdraw goods or services, change each listing too.
2. Open `/merchant/products` → **Add Product**. Choose the correct supplier and category. Enter a unique SKU, name, cost, selling price, reorder point and lead time. Start with **Inventory visibility** set to local while preparing the item. Save. New form-created products start with zero units at locations belonging to the shop. If no rows appear, have the owner create the shop’s first location at `/locations`.
3. In `/merchant/inventory` find the product and location. For a correction, enter the **new count**, give the reason and select **Save**. If the system shows 12 and you counted 15, enter 15. Refresh and check the row. Use **Receive or issue stock** for deliveries and issues.
4. In **Edit**, review public title, description, search tags, prices, availability, media and shipping eligibility. Keep internal costs and notes out of public fields. For validated image uploads use image files no larger than 5 MB each.
5. When authorized to publish, choose **List on marketplace** in merchant inventory. This switches the product to both local and marketplace use and activates its public listing. Verify the result in a signed-out catalog and check the cart price with a customer account. **Keep private/local** removes the public listing from the catalog while retaining stock. If you only have catalog access, use the product editor or ask an owner to verify publication. Stock adjustment permission alone does not grant publication rights.

Use `/merchant/catalog` for **Marketplace Preview**. Compare listing status, visibility, product status and scope. For public discovery look for active, public, public and either marketplace or both, respectively. Check the separate private/local section for items kept off the market.

### Take a physical count

With stock adjustment permission, open **Merchant → Inventory → Physical counts**. Choose an assigned location and select **Start count**. Check the listed products against the site. The sheet includes existing stock rows assigned to this shop and location. Resolve any missing products before counting.

Count all units physically present, including reserved units. Enter each observed total in single units, including zero where applicable. Enter a reason and choose **Post count**. A count of 95 against 100 expected records a variance of −5. Unchanged rows create no movement. You can reopen a posted sheet from **Physical counts** and check the adjustment in **Movement history**.

An open sheet saves the expected balances. Entries are saved when you post. If stock changes, use **Cancel count** and start again. No partial adjustments are saved when a line fails. A posted count cannot be edited.

### Receive or issue stock

In **Merchant → Inventory**, open **Receive or issue stock**. Choose **Receive stock** for incoming units or **Issue stock** for units leaving the site. Select the product by name and SKU, choose the site and enter the quantity. A reason is required for issues and optional for receipts. Select **Record stock entry** and check **Movement history**.

For single units leave **Units per pack** at **1**. To remove five from 80, issue **5**. The resulting count is 75. For two cartons of 24, enter **2** packs and **24** units per pack. This adds or removes 48 units.

To reuse a conversion, edit the product with catalog permission. Under **Saved packs**, enter the base unit, pack name, whole number of base units per pack and effective date. Choose **Save pack**. In Inventory, select the matching SKU under **Saved pack**. This replaces the manual multiplier. To change a pack, save the same name with a later effective date. The base unit stays fixed and previous movements keep their original conversions.

You can only issue available units. A receipt can create the first balance for a product at an assigned site. Both actions require stock adjustment permission. Use the count form for a physical recount and the transfer form for moves between sites. Both use single units.

### Monitor low stock

Set **Reorder Point** when editing a product. The merchant dashboard lists up to five products with the fewest available units below their reorder points. This uses the total across sites after subtracting holds. For example, 100 on hand with 91 reserved leaves nine available and triggers a warning at a reorder point of ten. Check individual sites in **Inventory** before replenishing.

### Reserve and release stock

On an assigned site's row, choose **Reserve stock**, enter the number of individual units to hold and a reason, then select **Reserve**. You need stock adjustment permission. **Available** drops while **Current** stays the same. Counts, transfers, issues and shipments protect reserved units.

Optionally enter a future date and time in **Expires (UTC)**. The background worker releases the hold when due. Leave this field empty for a hold that lasts until manual release. Confirmed orders deduct stock separately.

To release a hold early, enter a **Release reason** and choose **Release**. A blank reason is saved as “Manual release”. Open **Movement history → Released holds** to check the reason and release time. If you see reserved units without a matching hold, ask a manager to review the original records. Only holds created through this workflow have release controls.

### Transfer stock between sites

In **Merchant → Inventory**, open **Transfer stock** on the sending site's row. Choose another site belonging to the selected shop, enter a positive whole number of available units, add an optional reason and select **Transfer now**. Check both balances after submission. Reserved units stay at the sending site.

You need permission to adjust stock, two sites assigned to the shop and available units at the source. If the connection drops, refresh Inventory and check both counts before opening a fresh form.

### Check movement history

On the Inventory page, choose **Movement history** for the product and site you want to check. Viewers can open this page. The newest 25 entries appear first. Use **Older movements** and **Newer movements** to browse.

For a transfer of 20 units, look for **−20** at the sending site and **+20** at the receiving site. Compare the before and after counts, who recorded the change and the reason. Older records without both counts show **direction unknown**. History covers movements recorded for the selected shop and site. Unassigned sites need an ownership review.

If you also manage the catalog, the entry shows the product's unit cost and currency at posting when available. Older entries without a saved cost leave it out. Changing today's product cost leaves earlier entries unchanged.

### Change multiple products

Use **Duplicate** to open a copy with a different SKU. Review its price, stock and publication before use. For bulk edits, select the intended rows, set status or scope, leave other fields at **No change**, then choose **Apply to Selected**. Check each public result because a bulk change may leave the separate listing hidden.

For imports, **Export CSV** first and keep an untouched copy. Preserve the exact header order. Use one line per product, a unique SKU, a name, a category and the exact name of a supplier you manage. Matching SKUs update existing products. A new category name can create a category. Try one row, choose the file and **Import**, then check the created and updated counts. If import fails, export again and compare before retrying. Earlier rows can already have been saved. Verify location counts and visibility separately.

### Fulfill orders

1. Open `/merchant/orders` and check every pending item with the same order number. Choose **Confirm entire order** on one line and select **Update**. All pending lines enter processing together. Confirmation immediately deducts their quantities from available stock across the shop's locations. If any line is short, no line changes. Check manual holds and available quantities before retrying.
2. Choose **Packed** for each prepared line. Verify payment with the operator before shipping. Choose **Shipped**, enter the **new total shipped** for that line and add tracking as appropriate. Select **Update**. For example, shipping two of five means entering 2. After sending another unit, enter 3. Shipment leaves confirmed stock balances unchanged.
3. Choose **Cancel remaining units on this line** to cancel only the unshipped quantity. After shipping two of five, cancellation restores three to their original sites. Repeat on each remaining line to cancel the rest of an order. The shipped units remain eligible for **Delivered**. The original order amount stays visible. Stock cancellation does not refund a payment.
4. Check shipped and cancelled quantities in the saved row. The customer can see the same quantities in order details. Orders stay **Partially fulfilled** while shipments and outstanding units coexist.

Older lines already processing or packed before confirmation deductions were introduced still deduct at shipment. These must ship in full from one site. Avoid entering a second stock issue for an order.

When correcting a count, enter a reason such as “Damaged on receipt”. Enter a whole number at least as large as the reserved quantity. If someone changed the count while your form was open, refresh the page and recount before saving.

### Offer services and schedule work

At `/merchant/services` choose **Add Service**, select the provider, enter the offering name, category, description and starting price, and add gallery or before/after images if useful. Set both status and visibility to public for discovery. Save and check `/services`. Pause or make the offering private to withdraw it.

At `/merchant/service_bookings` review requests, dates and the calendar. Open **Estimate PDF** for a quote. Set the date, time and duration with the next allowed status and select **Update**. A request can be accepted first or scheduled directly. Continue from scheduled to in progress to completed. Cancellation is possible until completion. Check the booking number and new state after saving.

### Manage shop locations

An owner or authorized manager can open `/locations`, add a site and enter its name and address. Assign a location manager only if that person has a qualifying staff role and active shop membership. You can leave the manager unassigned. Saving a site creates zero stock rows for the account’s existing products. Check `/merchant/inventory` before entering physical counts. Shared, unassigned legacy sites require a separate ownership review.

### Manage enterprise access

Use `/merchant/account_settings/edit` for account and profile settings and **Save Settings**. At `/merchant/members` add an existing user's email. Check the assigned role, change it as needed, or disable and later re-enable membership. Keep at least one active owner or administrator. Individual shops support one active member.

| Merchant role | Usual responsibilities |
|---|---|
| Owner or admin | All shop operations and enterprise team access |
| Manager | Operations and account settings, excluding membership and role management |
| Catalog manager | Products and listings |
| Inventory manager | Stock management and location permission, subject to back-office access |
| Order manager | Orders and fulfillment |
| Service manager | Offerings and bookings |
| Support staff | View orders and manage bookings |
| Employee or viewer | View inventory and orders |

These are shop roles. A shop admin does not become a platform administrator.

## Internal stock and administration

- At `/dashboard` review inventory indicators. In `/inventory` filter by location, locate the product, open the adjustment dialog, enter the reason and final count and choose **Update Stock**. Verify the product and site after saving. Correct mistakes with a new adjustment so the history remains available.
- Platform admins and regional managers can work across locations. Location and department managers adjust their assigned location. Employees can read assigned stock. Clients can enter the back office but have no assigned stock rows under the current rules. A location appearing in a filter does not grant access.
- Authorized staff use `/suppliers` and `/locations` to create or edit records, then `/products` to maintain catalog records, pricing and replenishment fields. Open a product for barcode and QR options. Check linked stock and open orders before removing anything. Hiding a marketplace listing is sufficient to stop advertising it.
- At `/admin/users` edit a user's platform role and location. You cannot change your own role. Regional managers cannot manage or assign admins or regional managers. Use shop membership for shop-specific access.
- Platform admins review `/admin/reports`, record a disposition (reviewed, resolved or dismissed), and use `/admin/moderation` for **Hide** or **Suspend** when appropriate. Changing report status is separate from acting on content. Recheck the public result. Admins and regional managers can review platform totals at `/admin/analytics`.

## When something looks wrong

For a missing page or denied action, check the account, role, shop, assigned location and current item status. For a missing product, clear filters and verify publication and visibility. For a failed save, check the highlighted fields and refresh before repeating a payment, booking or stock change. Send support the path, time, account type, item or order number, expected result and exact error. Omit passwords, payment details and other customers' data.

## Basic Inventory workflow

Register through /merchants/sign_up, choose USD or KES and sign in at /merchants/sign_in. New shops start with a Main location. In Products, create a product with a SKU, category and selling price. In Local Inventory choose Receive or issue stock, select the product and location, and receive whole units. Existing shops without a site can use Locations to add one.

Open Sales from Local Inventory. Select the product and location, enter units sold and optionally the customer's name, then record the sale. Each submission sells one product at the saved price and shows its total in sales history. Check history before retrying. Only members with both stock adjustment and order management rights can record sales. Reserved units are unavailable.

## Basic Property and Patient workflows

Open the relevant product landing page and choose **Create business account**. Each independently installed application has its own accounts and login. Register the business name, owner details and USD or KES currency. Currency stays fixed after registration. Owners, administrators and managers can use the basic Property and Patient modules; other roles cannot read or change those records. Use **Choose business** to select another active membership. **Business settings** changes the selected business name.

In Smart Property, open **Properties → Add property**, enter a name and optional address, and save. Treat each directly rentable premises as a property for this baseline. Open **Tenants → Add tenant**, select the property, enter the tenant's name and optional phone/email, and save. Uncheck **Active** when the tenancy ends. Once rent is recorded, create a new tenancy record for a different property to preserve the original history.

Open **Rent → Add rent entry**, choose the tenant, enter any date in the rent month, the amount due and the cumulative amount paid, then save. For 500 due and 200 received, the balance is 300. Edit that same month's row and enter 500 when another 300 is received. Amount paid is a total, not an additional payment. Duplicate tenant/month entries and overpayments are rejected. Tenant and month remain fixed after saving. This baseline uses manual monthly totals; automated recurring billing and separate receipt ledgers remain in the backlog.

In Smart Patient, open **Patients → Add patient**, enter a name and optional birth date/phone, and save. Check the record ID when names are alike. Open **Appointments → Add appointment**, select that patient, enter the local date/time shown on the form and practitioner name, and save as scheduled. Use **Edit** to reschedule or mark completed or cancelled.

Open **Consultations → Add consultation**, confirm the patient ID, enter the local consultation date/time and notes, then save. The list shows your name as author. Saved consultation notes cannot be edited or deleted; add a new consultation referencing the earlier record ID to correct it. Current clinical workspaces and clinician-authored medication records are documented below. Automatic conflict resolution and electronic prescriptions are not provided.

Forms show validation errors without saving invalid records. If another person changed a record while your form was open, return to the list and reopen it before editing. Lists show 25 records per page with older pages available. No delete action is provided for these basic domain records.


## Smart Patient core workflow

Open Smart Patient on port 3002 (or its configured clinic hostname). Staff use `/patient/sign_in`; patients use `/patient/portal/sign_in`. Explicit clinical roles determine access. A new practice starts with administration only and no Inventory or Property role; invite authorized staff before documenting care.

1. Reception registers/searches patients using stable identifiers, verifies possible duplicates and updates demographics with audit history. Never merge records automatically.
2. A patient requests an appointment, or reception schedules one directly. Reception assigns a physician, checks the patient in and records the reported complaint. Authorized triage staff record intake/vitals and mark readiness; reception does not receive clinical documentation permissions.
3. The physician reviews the same patient, records an encounter, measurements, treatment goals/tasks and medications. Saved encounters/observations are append-only; corrections preserve originals. Material care-plan/medication changes retain version snapshots and reasons.
4. Tracking supports source metadata, controlled compatible units, complete historical filtering, labelled chart sampling and full CSV exports. Arithmetic values are separate from recorded observations; missing inputs remain unavailable. See [measurement conventions](patient_measurements.md) for formulas and limitations.
5. Billing staff issue invoices and document manual payments/adjustments/reversals; no money is collected. Administrators review actual practice metrics without automatically receiving clinical-note access.
6. Physicians verify observations and explicitly release current information to the patient. Portal patients review only their own released records, plans, medications, appointments and statements, submit reports and send plan feedback. Reports await review and cannot overwrite clinician entries.

Property and Patient times use Africa/Nairobi (EAT) by default; stored timestamps remain UTC. Registration, demographic and appointment forms preserve validation/locking; no clinical history delete interface is provided. The sections below explain invitations, role workspaces, treatment/medication documentation, billing and reporting. Use fictional records for demonstrations.

## Restored Smart Inventory workflows

Start Inventory with `ruby bin/suite inventory db:migrate`, then `ruby bin/suite inventory`. Its default `/` page is the public marketplace, not the suite product landing. Browse/search/filter/sort products, open merchant storefronts and view details without signing in. Customer sign-in and signup are available through the marketplace; merchants have a separate **Merchant sign in** link. `/apps/inventory` remains an optional product information page.

Customers stay in shopping navigation after signing in, even if they also belong to a merchant business. **Workspaces** explicitly switches between shopping and authorized business operations; it never grants permissions. Customers can adjust/remove cart lines, submit an order, retrieve its confirmation/history/status and edit basic account details. Changing email requires the current password. Carts continue to require customer sign-in and accept goods from one shop at a time.

Employee business members see **Daily operations** with only their permitted tasks; receiving/fulfillment is available only to roles explicitly granted those permissions. Managers retain the operational dashboard, products, stock, orders, procurement and reporting. Owners/admins additionally retain business configuration and team management. The displayed role reflects the membership, not merely the enterprise account type. A manager cannot use team-management routes, and employees cannot request business analytics or their CSV export.

Public availability reports **In stock**, **Out of stock**, **Preorder**, **Unavailable**, or **Availability to be confirmed** without exposing internal counts/reservations/costs. Known shortages block checkout. Preorders and legacy listings without stock rows create pending requests; all orders still require merchant confirmation. Checkout does not deduct or reserve stock. Confirmation, cancellation and fulfillment retain their existing stock rules.

From the owner/manager dashboard or merchant profile, open **Purchase orders**, choose an authorized supplier and its products, enter quantities/agreed unit costs and save. Mark the purchase **ordered**, then select an explicit receiving location and **Receive purchase**. All receipt lines post together or none do; a retry cannot credit stock twice. Final receipt records are retained. The legacy back-office `/purchase_orders` URL is available to authorized platform inventory administrators/managers; legacy unowned records keep their identity.

**Sales history** (`/sales`) and individual printable sale records preserve manual/legacy transactions and historical prices. Modern manual selling remains at `/merchant/sales`. **Saved demand forecasts** (`/forecasting`) displays authorized stored estimates with date filters; it does not generate predictions or validate stored confidence values. Missing values remain unavailable.

An unpublished shop with separately published goods exposes only that public catalog and published ratings. Its draft branding/contact/address remains hidden. Paused, discarded or inactive merchants are withdrawn from public discovery. Merchants must deliberately publish their goods; restoring the marketplace does not publish private products or reseed existing databases.


## Smart Patient clinical workspaces

Use `/patient/sign_in` for staff and choose the practice and explicitly assigned role at `/patient/workspace` when more than one is available. Physician, Receptionist, Triage, Billing and Administrator views have different permissions. An Inventory role is not a clinic grant. Practice administration manages configuration, staff and business operations; it does not automatically open medical notes or observation entry. New practices start as administration-only. Authorized administrators invite staff or explicitly assign clinical roles under Staff and permissions.

Reception schedules appointments, assigns an authorized physician, checks arrivals in and records the patient's reported complaint. Triage staff can document intake and vital signs without acquiring physician documentation permissions. The physician opens the same patient's encounter, reviews history and saves a draft or completed consultation. Completing or correcting a draft/note appends a linked historical record; terminal appointments cannot be silently reopened. There is no automated clinical prioritization or triage score.

To enable patient access, verify identity/email and create a patient invitation from the authorized profile action. Share its expiring link privately; activation lets a new patient account choose a password. Existing accounts confirm their current password; use recovery first if it is forgotten. The patient signs in at `/patient/portal/sign_in`, without any staff membership. Revoking an invitation or active access takes effect on subsequent requests. Forgot password sends recovery instructions through the configured mail channel; recovery links expire and cannot be reused.

## Patient measurement review and release

Tracking accepts the supported units listed in **Clinical measurement catalog**, retains the original entry, and shows normalized comparable values separately. Source reference intervals and collection details may be recorded without assigning universal reference ranges. Full history is retained; large charts clearly label their sample size and complete filtered CSV remains available. History and calculations identify correction chains and effective inputs.

Physicians can verify/reject observations, then explicitly release or withdraw patient visibility with a reason. Patients use **My measurements** to review released results, filter/export their own visible history, submit permitted measurements and correct their own reports. Patient reports are labelled and await clinical verification before contributing to calculated summaries. Internal notes are not released through measurement exports. A potential duplicate registration requires review of the linked matches and a documented acknowledgment before creating a distinct patient; no automatic merge occurs.

## Treatment plans and medication documentation

Physicians open **Treatment plans** from navigation or the patient profile, record the responsible physician and encounter, dates, status and clinical documentation, and keep patient instructions distinct from internal notes. Add quantitative or qualitative goals and activities, document reviews/outcomes and reasons for changes, and inspect the complete version history. Progress reflects documented measurements against entered targets; it does not establish treatment causation. Plan and goal/task changes require a new release before updated content reaches the patient.

Under **Medications**, record clinician-authored medication details, prescriber, instructions and documented supply. Use **Reconcile or change medication** with a reason to change status or discontinue; historical versions remain. Supply estimates describe records, not actual medication use. Print summaries using the print action. Release the current medication version explicitly. Patients see released instructions and can send plan feedback or report adherence, side effects and progress through their own observation records. No automated prescribing, dose recommendations or interaction checking is provided.

## Patient billing and practice reports

Authorized Billing/Administrator staff manage the charge catalog, create draft invoices, add catalog-price snapshots or custom lines, confirm discount and configured tax, then issue invoices. Issued prices cannot be silently edited. Record manual full/partial payments, refunds, credits/debits or full reversals with dates, references and reasons. Amounts cannot create a negative balance or refund more than net recorded payments. A void retains the invoice and is permitted only before financial entries exist. Print invoice/receipt history, filter/search statements or export CSV. Patients can see only their own issued/void statements, balances and recorded payments; internal financial notes remain private. This application does not collect money.

Administrators open **Administrative analytics** for persisted patient/appointment/workflow metrics, date/provider/status filters, distributions, financial summaries by currency, aging, CSV and printable definitions. Charges, payments and recognized revenue are distinct; unsupported metrics are marked unavailable. Administrative reporting alone grants no clinical-note access. Patients request future appointments under **My appointments**; reception confirms and assigns the provider on the same record, and the patient can follow its status.

## Smart Property roles, leases and maintenance

Property Managers use `/property/sign_in`; tenants use `/property/tenant/sign_in` after a manager invitation. Only these two operational roles exist. An Inventory or clinic role does not grant Property access. Choose the explicitly authorized workspace if several are available. Manager property/tenant screens retain existing records and add essential details, dates, notes and archiving; tenant contact updates never alter assigned property or manager-only notes.

Create a lease under **Leases**, select the property and its tenants, enter term/rent/deposit/due day and upload existing PDF/plain-text documents or PNG/JPEG/WebP photographs. Up to ten files of 10MB each may be added per upload. Documents append rather than replace. Release the lease to associated tenants when ready. Record a linked renewal for a new term; finalized dates and tenant links remain historical. Downloads remain authenticated and scoped even when a signed Rails attachment URL is known.

Under **Maintenance**, managers record requests received by phone/email/messaging/in person, assign a responsible manager and update status/resolution. Tenants submit requests for their own tenancy and exchange recorded messages. Manager-only notes/messages never appear in the tenant workspace. No external messaging service, contractor platform or payment collection is involved.

## Property manual payment and condition records

Under **Payment records**, record rent or a security deposit, its calendar month, actual due date, amount due and cumulative amount already received. Enter a receipt date and descriptive method/reference when recording money already received; this form does not collect money. Open a record to append a partial/full manual receipt. An overpayment is rejected. Use **Correct cumulative record** with a reason/date for an erroneous total: its signed adjustment is preserved alongside earlier receipts. Currency is fixed to the workspace. Historical opening totals without a known receipt date remain labelled unavailable; no late status or fee is invented when the due date is missing. Tenants can review only their own balances and receipt history.

Under **Condition records**, record move-in, periodic, move-out, damage or maintenance condition, room/fixture, description, repair status and optional documented cost/photos. Saved records are historical; add a linked follow-up for a correction or repair. To release a manager record, associate it with the tenant or lease and select release. Unassociated/private records stay manager-only. Tenants can submit their own damage/condition reports and see their own submissions and explicitly released records; manager notes and other tenancies remain private. No liability, legal decision or security-deposit deduction is assigned.

## Frozen MVP correctness updates

Appointments use the clinic-local calendar date: future scheduling, rescheduling and cancellation remain available; check-in/intake/consultation/completion cannot precede the appointment's calendar date, and no-show cannot precede its scheduled time. Same-day early arrival and retrospective documentation remain supported. Historical records are retained.

Marketplace availability and checkout count only explicitly owned, allocatable stock after holds. Unresolved historical stock remains visible internally but is not advertised as available; ask an authorized operator to resolve ownership without altering quantities. Checkout still creates a pending request and stock is deducted at confirmation.

After the session-security correction everyone must sign in once. Password changes invalidate previous signed sessions; permitted contact edits do not. Inventory password recovery remains operator-assisted; no new reset screen has been added.

## Simplified Inventory Owner and Manager workspace

The merchant sidebar now contains Dashboard, MyStore, Transactions, Contacts, Messages and Profile. Tabs open the existing records directly. Customers continue to shop through their existing interface; employees keep their assigned operational permissions.

- MyStore → POS: click a category's product, choose a location/quantity and complete the existing single-product manual sale. MyStore → Products contains Add Product, search/category/price sorting, Edit and Duplicate. Import/export and bulk status/scope changes are expandable. Completed sales have View/print only.
- MyStore → Inventory: All products is the default. Published and Local only use actual marketplace visibility. The green dot means publicly visible. Expand Manage for movement history, count corrections/reasons, holds, transfers and publication; Receive or issue stock and physical counts retain their original forms.
- Transactions → Completed sales shows existing manual sales. Store orders means the existing purchase/procurement workflow; Customer orders retains confirmation/packing/shipping/cancellation. Expenses is unavailable in this MVP. Pending checkout still does not deduct stock; merchant confirmation does.
- Contacts shows authorized existing supplier records and customers from this business's orders. It does not create a vendor address book or permit editing another customer's account. Messages reuses Inbox and Notifications.
- Profile opens company details directly; Team/Locations/Settings remain permission-controlled. Help and Contact us remain unavailable. Sign out ends the existing session. Multiple businesses use the existing selector.

Dashboard counts public product listings/total products, distinct pending customer orders and pending line values, and today's existing manual-sale transactions/value (UTC). Sales movement rows and order lines are not counted a second time; unknown historical amounts show unavailable. See [the merchant UI completion register](merchant_ui_register.md) for exact scope and prototype differences.

## Essential merchant business workflows

Owner/Manager workspaces retain the approved navigation. Under **Contacts**, Suppliers and Customers are business-owned directories with search, name sorting and Active/Archived filters. Add a supplier's contact details and select existing supplied products; this does not change who owns those products or publishes them. Archive a supplier contact without pausing its storefront or deleting procurement history. Customer contacts are independent from platform accounts; optionally link an existing order customer. Editing a contact never edits that customer's login.

Under **MyStore → POS**, expand **Search products** only when needed (name, SKU or supported barcode), or choose products by category. Click to add, adjust each quantity or remove a line, choose a business location, and optionally select a contact or enter a walk-in name. **Complete sale** records every line together and opens one printable receipt. Missing stock or a failed posting cancels the entire transaction. Repeating the same submission cannot deduct stock twice. Completed sales are read-only and appear once in the directory and dashboard transaction count.

Under **Transactions → Expenses**, record a dated, categorized expense in the business currency. Search or filter dates/category to see the selected-period total. Open **Correct expense** to amend a mistake with a reason; **Correction history** retains previous values and staff attribution. Expenses have no delete action and do not post inventory. Procurement does not create an additional expense automatically.

Under **Transactions → Store orders**, choose a supplier and its supplied existing products, quantities, agreed costs and receiving location. Save, then **Mark ordered**; neither action increases stock. Enter actual quantities received (zero for a line not delivered) and **Receive purchase**. Further receipts can complete the remaining quantities; overreceipts and conflicting retries are refused. Receipt history retains locations, quantities, dates and agreed costs. Cancelling an unreceived order leaves stock unchanged. Historical purchases with unknown ownership retain their established supplier-authorized history access; explicitly resolve ownership before using them in a business workspace.

## Simplified Patient workspace

Provider navigation is Dashboard, Patients, Appointments, Reports and Profile. Open a patient once and use the horizontal chart tabs to switch information, flowsheets, results, MAR, notes, visits and prevention. Chart-specific forms retain the selected patient and return to that chart. Staff configuration, practice analytics and billing remain accessible through Profile only when the active clinic role permits them. Administrators see only patient information, basic vital signs and appointment visits; receptionists still require separate clinical-triage authority to enter observations.

Provider and Administrator dashboards show today's schedule without appointment metric cards. **Reports** contains Today/All dates appointment totals, checked-in counts, completed appointment counts and status counts. Provider reports are bound to the signed-in provider's appointments and current completed consultations within the selected clinic. My patients means patients with that provider's recorded activity, not a permanent assignment; the system has no assigned-provider field. Only that provider's completed consultation totals appear. Latest BP requires timestamp-matched components; missing inputs remain unavailable. Administrator Reports has appointment activity only, with no clinical or provider-performance table. Existing operational/financial analytics remain under Profile, excluding clinical totals and provider workload comparisons in both display and CSV.

In Flowsheets or laboratory Results, choose **Record observations**. A separate, grouped form opens with the current local date and time. Enter one or several supported values; leave unrelated cells blank. Add optional Notes, then Save or Cancel. Providers can save notes alone; basic-vital staff must enter a vital sign with their notes. Empty saves are refused and failed batches save no partial values. Historical records stay unchanged; use History and source records for audited corrections, review/release and full filtered CSV. Click a measurement label for its trend/chronology. Older columns are paginated, and missing values are dashes rather than zeros.

Use the **⋯** button beside an editable value to change its supported original unit or enter optional source details in the shared dialog. Apply changes there before saving the form. The grid keeps units and the latest sample’s documented interval beside the observation label; each historical result retains its own interval and provenance in source history. Optional **Source range** controls require provider confirmation that a documented interval applies to this patient, sample, age, sex and context. High/low flags use that result's unit and source, never a universal preset. Values without a valid applicable range remain neutral. Results keep observation time distinct from entry/verification time. MAR medication schedules do not mean a dose was administered; unsupported imaging, screening and vaccination modules are not simulated.

The patient portal uses Home, My record, Appointments, Messages & notifications and Profile. Home offers Schedule appointment, Manage visits, Messages, Medications and Test results. Your updates shows actual upcoming appointments and verified, released laboratory results; messaging and vaccination reminders are unavailable. My record contains personal information, health trends, released results, medications, released visit summaries and clinician-authored education. Own unverified reports are labelled; unreleased staff information and unreleased medication/plan revisions remain hidden. Profile retains statements, identity selection and recovery. See [the workspace register](patient_workspace_register.md) for implemented behavior, missing structured fields and actual verification.

## Property Manager contextual workspace

Managers enter **Properties** after sign-in (choose an authorized workspace first when required). Search and open a property card. Its tabs are **Units**, **Maintenance**, **Payments** and **Property profile**. Maintenance requests belong to Maintenance. Use a property card’s Actions menu to edit it; Add tenant stays visible in the property header. Units opens the existing rental record, with **Tenants**, **Condition**, **Lease**, **Payments** and **Maintenance** tabs; the Units breadcrumb returns to the property. Open a tenant name for contact information and editing. Creation, renewal, condition follow-up and payment actions retain the selected context.

This installation stores each property as one rental record; it has no independent building/unit hierarchy. Units therefore shows that same record, labelled Whole property when its unit number is absent. Add Property creates another existing-style rental record; Add Unit is unavailable. Occupancy uses the explicitly recorded status, independently of tenant/lease status. Missing or ambiguous monthly rent is labelled rather than guessed.

Payments shows all recorded periods; the visible rent-period filter is removed. Summary cards total rent obligations and cumulative payments against them, excluding deposit rows. Use Create rent obligation for a new amount due and Add payment on an existing obligation for manual receipts, partial payments, correction history and printing. No payment is collected. Maintenance New/Pending/Completed filters group the existing statuses; they do not replace them. The property and unit logs show the same records. Profile contains identity/organization information, existing manager access controls, workspace selection, recovery and sign out. Tenant navigation and private-record release rules are unchanged. See the [workspace register](property_workspace_register.md) for exact limitations and verification.

### Property rental units and clinical recording preferences

Property Managers open **Properties → selected property → Units** to add/edit rental units and open each unit's tenants, lease, payments, maintenance and condition records. Existing standalone properties retain their original records under one compatibility unit. Select the appropriate unit when registering a tenant or recording unit records. Changing monthly rent does not rewrite rent obligations or historical receipts.

Smart Patient Providers use **Profile → Clinical measurements → Actions → Edit measurement** for practice recording preferences. Only supported units/types are available. Optional reference defaults need a documented source/context and must be confirmed for the particular patient/sample during recording. Settings changes affect future recording; historical values, units and reference intervals remain unchanged. See [measurement conventions](patient_measurements.md).

## SmartSuite public websites and sign-in

The SmartSuite corporate page introduces the applications. Smart Property and
Smart Patient software websites describe the software; a property's assigned
website describes that property, and a clinic's assigned website describes that
clinic. Only explicitly approved public information is published. Property
availability and unauthenticated viewing/clinic inquiries are not automatically
published or submitted; use the displayed contact details.

Use the **Resident / Manager** or **Patient / Staff** sign-in on your organization's
assigned website. Public website access grants no private access. Existing
organization permissions and patient release rules still apply. Managers retain
access to all properties in their authorized organization. Where several
workspaces are authorized, the existing explicit selection remains available.
Tenant **My home** shows contact details; **Edit contact information** opens the
existing protected form. Unit tenant tables separate current and previous
records, retaining pending tenancy status when present. No roles or business
posting rules have changed.
