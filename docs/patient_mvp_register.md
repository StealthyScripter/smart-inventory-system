# Smart Patient MVP completion register

Scope: dashboard, patients, appointments, encounters and longitudinal information tracking. Advanced clinical analytics and all deferred integrations remain excluded.

## Plan and delivery

| Milestone | Result |
|---|---|
| Inspect architecture and reuse authentication/organization access | Complete; active owner/admin/manager membership required, organization-scoped lookups |
| Historical measurements and calculations (`c82aefb`) | Complete; stable patient identifiers, duplicate detection, catalog units, attributed observations, immutable correction chains and arithmetic summaries |
| Preserve existing suite prerequisites (`21dcac0`) | Complete; existing baseline committed unchanged with explicit user approval |
| Patient workflows (`8546126`) | Complete; clinic dashboard/sidebar, searchable patients/profiles, scheduling, authored encounters, tracking entry/latest/history/filters/charts/comparison/CSV, demographic and appointment audit history |
| Documentation and checks | Manuals, coding instructions and browser walkthrough updated; results below |

## Actual verification — 24 December 2026

| Check | Result |
|---|---|
| `bundle check` (Ruby 3.4.4) | Dependencies satisfied; CSV bundled gem declared explicitly |
| Full SQLite RSpec suite | **428 examples, 0 failures** |
| Full isolated PostgreSQL RSpec suite | **429 examples, 0 failures**; includes adapter-specific coverage |
| `ruby bin/rails zeitwerk:check` | Passed |
| Full RuboCop scan | **314 files, no offenses** |
| `bin/importmap audit` | No vulnerable packages found |
| Brakeman | **0 errors, 0 security warnings** (1 existing ignored warning) |
| New patient migration | Passed on SQLite and PostgreSQL; schema diff reviewed |
| Existing fictional data upgrade rehearsal | Identifier backfill preserved patient demographics, appointment and authored consultation |
| Browser through local Chrome, 390px and 1440px | Registration/sign-in, retrieval/profile, patient-preselected scheduling and consultation, observation entry, errors, corrections and trend passed; screenshots inspected |
| Restart persistence browser check | Same database retained patient, appointment, consultation, observations, correction history and chart after server restart |
| Access and integrity requests | Foreign organization/profile/history/export/correction denied; viewer/inactive membership/inactive organization denied; denied writes leave saved state intact; staff attribution ignores forged IDs |
| Documentation links / `git diff --check` | Passed |
| Clean committed-source checkout (`8546126`) | Fresh SQLite schema loaded, **428 examples, 0 failures**, eager loading passed; no untracked source dependencies |

All demonstration/test records are fictional. Browser databases, screenshots, logs and generated dependencies are excluded from commits.

## Boundaries and separately observed defect

- The approved prototype URL requires sign-in unavailable to this task. Functionality uses existing Rails conventions; exact visual fidelity remains unverified.
- No master-prompt attachment was provided. The catalog covers all explicitly requested measurements and basic lipid, renal and blood-count measurements; the attachment's additional list remains unverified.
- A fresh PostgreSQL run of the entire historical migration chain fails in `20250811190937_create_locations.rb`, because it references `users` before that table is created. This predates the patient changes and is left unchanged. The isolated PostgreSQL check loaded the committed baseline schema, then ran the new patient migration successfully, following the existing schema-loading setup workflow.
- Duplicate detection is a basic name/birth-date-or-phone check, not identity resolution. Model immutability can be bypassed by direct SQL; clinical history must be corrected through the application. Units are not automatically converted. Charts show up to 100 effective rows; history is paginated and CSV exports all filtered rows.

## Authorized simplified clinical workspace extension

The implementation at `d08dd0e` reorganizes the existing Patient application and adds only the explicitly authorized direct flowsheets and source-specific reference/trend presentation. It preserves the original observation/consultation history, normalization, corrections, permissions, clinical releases and patient identity. The clinic Administrator's new permission is limited to basic vital signs. Full gate: 542 SQLite / 548 PostgreSQL examples passed, real role-based desktop/mobile browser workflows passed, and restart persistence preserved 17 tables. No migration or production deployment. See [the detailed workspace register](patient_workspace_register.md) for scope boundaries and unsupported prototype elements.
