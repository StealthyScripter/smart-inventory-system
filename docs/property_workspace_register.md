# Property Manager workspace reorganization

Starting revision: `93d1b78` on `main`. Scope is the authorized Property Manager navigation and presentation reorganization. Existing Property data, financial services, lease rules, tenant access and history protections are retained. No model, migration, dependency, Inventory implementation or Patient implementation is changed. The pre-existing `db/schema.rb` diff is preserved and excluded.

## Design and navigation

The approved [Property Manager prototype](https://smart-property-manager-workspace.lightactor64.chatgpt.site), Sites version 1/source `2eabb7359ff7a9a50ae8ace5f23edacb2c0391cf`, was inspected from its authorized source and rendered locally at desktop and mobile sizes. The hosted prototype was neither changed nor published. The Rails workspace follows its sidebar, three-card Projects summary, property cards, consistent context headers, horizontal tabs, direct tables and simple forms, with a navy/blue theme, cool-gray surfaces and meaningful status colors. Tables and tabs scroll within their containers on small screens.

| Context | Navigation / reused records |
|---|---|
| Manager | Projects, Profile; the existing manager entry redirects to Projects. Multiple authorized workspaces still require the existing explicit selector. |
| Projects | Searchable cards and 25-record pagination; total authorized property records, occupied records / all records, new maintenance requests; Add Property uses the existing form. Archived records remain accessible and labelled. |
| Property | Property profile (default), Units, Maintenance, Payments. Consistent property identification, responsible person, explicit occupancy, period summaries and immediately visible new requests. |
| Unit | Tenants (default), Condition, Lease, Payments, Maintenance. Existing contact/history/detail forms, private lease files, linked renewals, immutable inspections/photos/follow-ups, manual receipt history and the same maintenance records. Back navigation returns to the parent's Units tab. |
| Profile | Existing identity and organization information, workspace selection, recovery, sign out and existing manager invitation/revocation controls. Last-manager protection remains enforced. |

All original routes remain. Context parameters control navigation only, never authorization. The active explicit Property membership and organization scope authorize every record; foreign context is rejected. Save/receipt/message/renewal/follow-up actions keep the canonical property context. Tenant pages retain their existing interface, own-record projections, release controls and private-file authorization.

## Definitions and preservation

- Existing `Property.occupancy_status` is authoritative: occupied and vacant are explicit; unknown is never silently treated as vacant. Current tenant records require both `active` and active status; tenant status does not rewrite occupancy.
- New maintenance means `submitted`; Pending groups `acknowledged` and `in_progress`; Completed groups `resolved` and `closed`. These are display groups, not new stored statuses. All existing transitions, resolution dates/notes, messages and audit history remain. Profile shows the latest ten submitted requests; the complete filtered, paginated log remains one click away.
- Payment periods select the existing charge month (current month by default, or All periods). Rent due and received are sums of the filtered rent obligations and their cumulative recorded receipts; outstanding uses those same amounts. Deposits remain separate charge rows, excluded from rent cards. This is neither cash-receipt-date accounting nor payment collection. Tables show tenant/unit balances, existing receipts and corrections; no automatic obligations or duplicate records are created.
- One active lease supplies the documented monthly rent. Missing rent is Not recorded; multiple active leases are explicitly labelled rather than arbitrarily selecting or adding rents. Existing co-tenant lease associations and historical tenant records remain supported.
- Condition follow-ups append records; finalized lease dates, attachment contents, signed payment events and private notes retain existing safeguards. Manager maintenance audit details are not exposed to tenants.

## Prototype discrepancies: existing data cannot support these elements

- The database has **no separate building/project-to-unit relationship or Unit model**. Each existing Property is already one rentable record, optionally with `unit_number`. Projects therefore lists these records, and Units exposes that same record as a single rental space (Whole property when no unit number exists). Property and unit workspaces share its identifier; they do not create or infer parent/child records. Independent Add Unit, aggregate multi-unit buildings and separate common-area identities were not invented. Names/addresses are never used to infer grouping.
- Property membership is organization-wide, not an individual assignment list. Managers see only records in their explicitly selected authorized Property organization; no new per-property role or assignment system was added.
- Structured legal owner and individually assigned manager fields do not exist. These show Not separately/individually recorded; `responsible_person` and the management organization are labelled by their actual source. Unit type uses the existing property type; no bedroom/category fields were invented.
- A maintenance request with no tenant association is labelled accordingly; this is not proof of a common-area location. No separate common-area hierarchy was introduced. Property and unit logs display identical request identities.
- Profile reuses the available identity, recovery and organization access mechanisms. No new general profile editor, organization settings engine, tenant portal or online payment function was added.

## Verification

Final automated, actual browser, persistence and security evidence is recorded in the completion gate below. Local scripts, fictional data, logs and screenshots are ignored under `tmp/property-workspace`; none is committed. This local verification does not constitute production approval or exhaustive accessibility certification.
