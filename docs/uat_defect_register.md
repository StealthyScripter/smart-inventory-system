# Frozen MVP — UAT defect register

Feature baseline: `6c67d40`. Feature development is frozen. This register records only acceptance verification and defects affecting already implemented workflows; it does not reopen the feature backlog. The original application completion registers describe earlier verification, not a guarantee that UAT will find no defects.

## UAT-01 — full Patient edit forms fail on immutable identity

**Observed:** In Chrome, the Physician's treatment-plan edit form returned HTTP 500 (`ActiveRecord::ReadonlyAttributeError: patient_id`) when changing its description. The browser submits the original patient identifier even when unchanged. Partial PATCH specs omitted that field and missed the failure. Medication reconciliation, draft invoice edits and service-catalog identifier resubmission use the same Patient form mechanism.

**Reproduction:** Four focused request examples failed on the frozen baseline. With an explicit active clinical workspace, submit a treatment/medication/draft-invoice edit including its original `patient_id`, or a service edit including its original `identifier`.

**Correction:** Patient-only record parameters type-check submitted immutable fields against the scoped saved record, reject changes with HTTP 400, and omit unchanged immutable fields before assignment. The underlying model/SQL immutability, organization scoping, change reasons, optimistic locking and version history remain intact. Shared Inventory/Property controllers, data models, schema and interfaces are unchanged.

**Verification:** Four reproducers pass; full suites pass **494 SQLite / 498 PostgreSQL examples** (four added cases). Real browser treatment edit/release, medication reconciliation, service-price update, draft invoice edit/issuance and plan archival pass. Existing issued prices/history remain retained. This is a blocking workflow defect fix, not a new feature. The fix is recorded on a separate UAT branch; `main` and the `6c67d40` feature reference remain intact.

## UAT-02 — legacy demonstration stock has unassigned locations

**Observed:** Copied historical marketplace fixtures showed 39 available paint units and accepted a two-unit pending order, but merchant confirmation correctly refused to allocate stock from shared locations with no explicit merchant owner. Public product availability sums those historical rows; confirmation requires owned rows and locations. The ownership mismatch remains an **important** legacy-data/display limitation, not evidence that ordinary owned-location ordering fails.

**UAT preparation:** Only the dedicated fictional `storage/uat_inventory.sqlite3` database was adjusted. Eight explicitly per-merchant locations were created and the copied stock/movement location references mapped to their evidenced account/product owners. Quantities, reservations, prices, order identities and movement history were conserved; the mapping was audited. No existing development/production database, schema, seed code or location-rehearsal safety guard was changed. The same order then confirmed, packed, shipped and delivered; available paint stock became 37 exactly once.

**Outstanding:** Review legacy ownership before using imported/shared-location stock operationally. Do not infer production ownership or run this fictional mapping as a production migration. A deployment with ambiguous stock requires a deliberate data-resolution decision; public legacy availability can otherwise exceed allocatable stock.

## Acceptance evidence and boundaries

The local UAT pack is in ignored `tmp/uat/acceptance_report.md` and `tmp/uat/manual_testing_guide.md`; it includes fixture-only credentials, actual results and prioritized operator issues. It is intentionally excluded from source control along with databases, attachments, logs and screenshots. All three local apps use separate persistent UAT databases. The application-specific previous fresh-chain/schema/upgrade evidence remains in the [consolidated completion register](suite_completion_register.md). UAT-01 is controller-only and requires no migration.

No real payment collection, clinical decision support, new role, architectural change or redesign was introduced. UAT remains distinct from production approval. Production hosting/secrets/HTTPS/mail/workers/storage/backup/restore and existing known inherited UI gaps require the acceptance report's operator review; no production deployment was performed.
