# Smart Patient completion workstream

Starting revision: `39169eb`. Working tree was clean. Inventory completion was explicitly approved before this workstream. Property remains gated and will not be developed here.

## Implementation plan

1. Establish explicit clinic memberships and independent patient identities; retain baseline records and migrate documented legacy clinic access. Deliver role-aware sign-in/workspaces, reception, appointment check-in/intake and physician encounters. Administrative reporting alone must not grant clinical access.
2. Complete the measurement catalog and original/normalized metadata, controlled unit conversion, database-backed historical integrity, complete filtered history/charts/export, review and patient release controls. Improve normalized duplicate warnings without automatic merging.
3. Deliver versioned treatment plans, goals/tasks, medication records and documented supply/adherence summaries.
4. Deliver decimal invoice snapshots and immutable manual payment/credit/refund/reversal records; administrative analytics from actual records with denominators/definitions and unavailable metrics where inputs are absent. Complete patient invitation/recovery, released information, requests and reported observations using the same records.
5. Match the authorized prototype's inspected design in the Rails frontend. Verify both adapters, migrations/upgrades, all primary clinical roles and patient access in browsers at 390/768/1440px (plus large desktop), restart persistence, security, clean committed source and full Inventory/Property regressions. Commit verified milestones and stop for approval before Property.

## Boundaries

No diagnoses, risk scores, clinical triage algorithms, automatic prescribing/treatments, device/clinical integrations, claims submission or real payment collection. Existing Inventory business logic remains unchanged. Patient accounts receive no staff membership merely to use the portal. Property remains unchanged.

## Evidence and status

- Baseline SQLite reproduced: 447 examples, zero failures. Starting Inventory gate had 449 PostgreSQL examples.
- P1 explicit clinical access/workflows: full SQLite 452 and PostgreSQL 454 examples, zero failures; 343 Ruby files linted without offenses; Rails eager loading passed. Complete fresh PostgreSQL migration chain through clinic access passed.
- Existing core request fixtures now assign explicit physician grants and sign in through the healthcare path. Original ownership/state assertions remain; new tests prove Inventory ownership alone does not grant clinical access.
- Existing active owner/admin/manager memberships are grandfathered as explicit administrator + physician grants only for accounts already containing patient records, preserving the old authorized care access. No new Inventory membership is automatically copied. Empty legacy practices can be explicitly bootstrapped as administration-only by the operator task; clinical roles still require a separate assignment.
- Authorized prototype version 2, source `e201a81d`, obtained read-only in the preceding audit; inspect its source and rendered reference before claiming design fidelity. No prototype publication is authorized or required.
- Physical conversions: [NIST Handbook 130, unit tables](https://www.nist.gov/system/files/documents/2019/12/17/2020-NIST-HB130-Final.pdf): inch = 2.54 cm; pound = 0.45359237 kg; °C = (°F − 32) × 5/9.
- Glucose conversion: [NIDDK Diabetes in America appendix](https://www.niddk.nih.gov/-/media/Files/Strategic-Plans/Diabetes-in-America-3rd-Edition/DIA_Conversions.pdf): mg/dL × 0.0555 = mmol/L. This approximate source factor will be versioned and original input retained. Other analyte-specific conversions are not inferred.
- The fresh PostgreSQL dependency was already fixed and verified in `ffbd935`; this workstream must preserve full fresh migration support.
- P2 catalog/history increment: 461 SQLite and 463 PostgreSQL full-suite examples passed. Both adapters migrated to the append-only history schema; focused tests exercise raw SQL UPDATE/DELETE denial, reviewed patient reports, release withdrawal, conversion factors and 405-record charts/full CSV. Eager loading passed. Whole-repository lint was run; twelve formatting-only offenses were corrected without changing behavior. Full clean migration/schema-load and browser/persistence rehearsals remain part of the final Patient gate.
- P3 treatment/medication increment: connected plans/goals/tasks, version snapshots, release invalidation, patient feedback, reconciliation and documented supply summaries implemented. Focused four end-to-end request examples passed; full adapter regression results recorded at commit verification. No autonomous treatment or prescribing features were added.
- P3 complete regression: 465 SQLite and 467 PostgreSQL examples passed; 370 Ruby files linted cleanly and eager loading passed. A transient SQLite lock arose when two local test jobs accidentally shared the test database; corrected by running SQLite serially, without removing tests or changing application logic. A portal correction-form regression found during the full suite was fixed before commit. Database migration passed on both adapters; final browser and restart checks remain pending.
- P4 billing/reporting/portal increment: 470 SQLite and 473 PostgreSQL full-suite examples passed, including PostgreSQL-only competing payment allocation. Manual ledger retries, price snapshots, rounding, refunds/reversals, issued-record protection, report denominators/missing metrics, patient statements and linked appointment requests are covered. Both adapters migrated successfully. Lint corrected eight formatting offenses. Browser role/responsive/persistence verification and clean migration/schema/upgrade rehearsals remain pending the final gate.
