# Smart Property workstream

Starting revision: `711b368`; working tree clean. The user explicitly approved Workstream 3 after the Patient gate. Inventory and Patient must remain functional.

## Plan

1. Preserve the existing Property/Tenant/RentEntry records and introduce explicit Property Manager membership plus independent TenantAccess, dedicated landing/sign-in/workspace selection and simple property/tenant screens.
2. Add basic leases with multiple tenant links and protected documents, maintenance requests/messages and tenant submission, then manual payment history and historical property conditions/photos.
3. Verify two application roles and ownership on every read/write/attachment; run full SQLite/PostgreSQL suites, fresh/schema/upgrade rehearsals, browser walkthroughs at 390/768/1440px, restart persistence, security and Inventory/Patient regressions. Update manuals and commit verified increments.

## Initial preservation and regression inventory

| Feature | Baseline behavior | Required action |
|---|---|---|
| Property records | Name/address create/edit/list, selected merchant account scope and optimistic lock | Preserve records; add essential metadata, detail/archive, independent Property Manager scope |
| Tenant records | Name/phone/email/active and one property; moving after rent blocked | Preserve identity/history; add essential contacts/dates and independent Tenant experience |
| Rent entries | Monthly cumulative due/paid, decimal balance, unique tenant/month, stale form rejection | Preserve totals/URLs; document receipts/adjustments without collecting payments |
| Permissions | Generic owner/admin/manager account membership | Replace new access inference with explicit Property Manager/Tenant access; grandfather only evidence-backed legacy property access |
| Leases/documents | Missing | Basic dates/rent/deposit/document history and multiple tenants; secure scoped downloads |
| Maintenance | Missing | Simple request/status/messages and optional attachments; tenant-own submission |
| Conditions/damage | Missing | Historical records, released tenant visibility and photos; no liability decisions |
| Tenant self-service | Missing | Own property/contact/lease/maintenance/payment/released condition access only |

Baseline SQLite: 473 examples passed. PostgreSQL baseline pending verification. No payment gateways, enterprise analytics, legal decisions, screening, external messaging integration or extra Property operational roles are authorized.

## Increment P1

- Baseline reproduced: 473 SQLite and 476 PostgreSQL examples passed before changes.
- Separate manager membership, tenant identity, sign-in/activation/recovery and workspace selection implemented. Existing-account invitations preserve shared passwords. New registrations create no Inventory/clinical grants.
- Additive migration retains existing Property/Tenant/RentEntry data; previous active owner/admin/manager permissions become explicit manager grants only for organizations with existing property rows. Empty legacy workspaces require an explicit operator grant, not automatic Inventory-role inference.
- Existing mixed baseline specs now explicitly sign into each application and grant Property membership. Patient signup still has no Property access; the expected result is the dedicated Property sign-in redirect rather than the old generic role denial.
- Property metadata/archive, contacts/move dates, own tenant contact updates, stale forms and audit history are retained. Lease/maintenance/payment-history/condition modules follow in the next increment.
- P1 full verification: 477 SQLite / 480 PostgreSQL examples passed; both adapters migrated successfully. Explicit grant denial, own contact projection, activation/password integrity, cross-workspace lookups and preserved core rent/stale-form workflows are covered. Full lint and eager loading passed. Module-specific browser/attachment/lease/payment/condition verification follows in subsequent increments.
