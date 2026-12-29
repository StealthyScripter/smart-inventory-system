# Approved interface implementation register

Baseline: local and GitHub main `6869d90b09cb5f1db9dc19352d52678f21b732fa`.
Reference: Sites version 3, source `f00ff43b7d396b499b9f572dacd204a2b89f4b40`.
The private hosted page returned HTTP 401; its exact source was retrieved through the owner's Sites connection and opened locally. Before application edits, 288 reference screenshots covering 96 page/view/state combinations were captured at 1440×900, 768×1024 and 390×844. These are references, not acceptance results.

Generated evidence stays outside Git in `tmp/final-interface-review/`. The existing `tmp/acceptance-review/` Inventory evidence is retained. The unrelated `db/schema.rb` working diff must remain unchanged.

## Route and functionality mapping

| Prototype screen | Existing Rails route | Controller / templates | Initial finding |
| --- | --- | --- | --- |
| SmartSuite | `/company`, company `/` | Suite / suite/company | Existing basic introduction; approved public layout missing |
| Property software | `/apps/property`, Property `/` | PropertyPortal::Landing / landing/index | Existing software introduction; approved presentation missing |
| Patient software | `/apps/patient`, Patient `/` | PatientPortal::Landing / landing/index | Existing software introduction; approved presentation missing |
| Property website | No existing route | None | Explicit hostname/property mapping and approved public content boundary required |
| Healthcare website | No existing route | None | Explicit hostname/account mapping and approved public content boundary required |
| Property manager portfolio/search | `/property/projects` | ManagerWorkspace#index / manager_workspace/index | Existing cards and search; proportions and unit summaries differ |
| Property tabs | `/property/projects/:property_id/:section` | ManagerWorkspace#show / shared/workspace_header and manager_workspace partials | Units, maintenance, payments, profile exist |
| Unit tabs | `/property/projects/:property_id/units/:unit_id/:section` | ManagerWorkspace#unit / manager_workspace partials | Genuine units and scoped historical records exist |
| Property/unit forms | `/property/properties/{new,:id/edit}`, `/property/units/{new,:id/edit}` | Properties, Units / records, units | Existing validated workflows; retain routes and persistence |
| Tenant details/forms | `/property/tenants/{:id,new,:id/edit}` | Tenants / records | Existing detail route; raw field layout differs |
| Lease detail/forms/history | `/property/leases` and member routes | Leases | Existing protected history/documents; retain actions |
| Payments/detail/forms | `/property/rent_entries`, `/property/tenant/payments` and member routes | RentEntries, TenantPayments | Existing financial semantics differ from simplified prototype demo; preserve obligations, allocation, immutable receipts |
| Maintenance/detail/forms | `/property/maintenance_requests`, `/property/tenant/maintenance_requests` and member routes | MaintenanceRequests | Existing status transitions, uploads and messages; retain |
| Condition detail/forms | `/property/conditions`, `/property/tenant/conditions` | Conditions | Existing append-only records and private attachments; retain |
| Tenant overview/home/contact | `/property`, `/property/tenant` | Overview, Tenancy | Separate overview and contact form exist; sidebar presentation differs |
| Property profile/help | `/property/profile`, `/property/help` | ManagerWorkspace#profile, Help | Existing team invitations, recovery and FAQ; preserve permissions |
| Provider dashboard | `/patient` | Dashboard | Existing daily schedule; no new metric cards |
| Patient directory/My patients | `/patient/patients?scope=mine`, `/patient/patients` | Patients | Existing encounter-based provider scope; preserve |
| Patient chart/tabs | `/patient/patients/:patient_id/chart/:section` | Charts / charts/show and shared | Existing clinical authorization, flowsheets, results, MAR, notes, visits |
| Record observations/results | POST to existing chart route | Charts / shared recording forms | Existing validated persistence/settings; preserve history and release |
| Trends | Chart measurement parameter / portal record measurement parameter | Charts, Care::Records / shared/trend | Existing numeric trends; preserve sampling/full CSV |
| Appointments/reception | `/patient/appointments`, `/patient/reception` | Appointments, Reception | Existing nested navigation and actions |
| Catalog/edit | `/patient/measurement_catalog`, `/patient/measurement_catalog/:measurement_type/edit` | MeasurementCatalog | Existing validated organization settings; preserve historical snapshots |
| Reports | `/patient/reports` | Reports | Provider-specific/operational administrator scopes must remain |
| Practice/team/services | `/patient/staff`, `/patient/clinic_services`, `/business/edit` where authorized | Staff, ClinicServices, Business | Preserve existing permission-aware entry points; do not invent clinic profile editor |
| Patient home | `/patient/portal` | Care::Summary | Existing five shortcuts and authoritative updates |
| Patient record tabs | `/patient/portal/record/{information,trends,results,medications,visits,education}` | Care::Records | Existing release/identity restrictions; preserve |
| Patient appointments | `/patient/portal/appointments` | Care::Appointments | Existing authenticated requests only |
| Messages/notifications | `/patient/portal/notifications` | Care::Summary#notifications | No general new-message workflow; retain available notifications |
| Patient/provider/admin profiles | `/patient/portal/profile`, `/patient/profile` | Care::Profiles, Profiles | Existing account information; prototype profile editing exceeds some existing fields |
| Help/account recovery | `/patient/help`, `/patient/portal/help`, product password routes | Existing Help, Passwords | Existing password-reset validation remains authoritative |
| Sign-in/registration/activation/workspace choice | Existing product and portal entry routes | Sessions, Registrations, Activations, Workspaces | Real authentication required; prototype role switching is demonstration-only |

## Explicit functionality and data gaps

- No existing public-property publication profile, public unit-availability approval flag, amenities catalog or photograph-management workflow. Private occupancy, rent, notes and documents cannot substitute for these. Public content must be explicitly supplied in operator configuration; no inferred availability or private attachment publication.
- No existing unauthenticated viewing inquiry or clinic inquiry submission. Use configured contact links; do not simulate successful submissions.
- No authoritative public healthcare services, hours, public photographs or credentials in the organization model. Publish only explicitly configured approved information.
- Prototype photographs, addresses, people, prices and contact details are fictional. They are reference evidence, not production defaults.
- Prototype sex/allergy structured fields, Prevention module and unrestricted editing/settings are not newly authorized business functionality. Retain existing supported fields and workflows; record unmatched controls as unavailable.
- Prototype financial forms simplify real obligations/receipts. Existing financial checks and distinction between obligation and payment remain visible.
- Multiple active memberships still require explicit selection. Presentation changes must not select arbitrary organizations.

Implementation and verification evidence are recorded below. Final visual acceptance remains pending. No older image contains this interface work.

## Verified source and review handover

Status: **Pending manual acceptance**. No exhaustive or pixel-perfect visual-match claim is made. The page register distinguishes rendered pages, workflow evidence, expected denials and unavailable prototype capabilities.

- Exact approved reference: `f00ff43b7d396b499b9f572dacd204a2b89f4b40`; initial pre-implementation 288 captures, expanded to **378** reference captures.
- Identified routes: **112 GET route definitions**, comprising **109 HTML page routes**, two scoped download endpoints and the excluded Inventory product alias. **109/109 HTML route definitions rendered** across the retained/final evidence. This does not establish every possible role/record/workflow combination.
- Gallery lists **678** final-source/workflow images. Earlier captures are retained separately. Each entry identifies viewport, route, role, reference pairing and remaining differences. Unpaired legacy/details are explicitly unverified comparisons.
- Real-browser workflows: genuine standalone/multi-unit creation, tenant details, separately scoped rent obligations/receipts and maintenance with property aggregates; patient registration, catalog units, individual observations/results and trends; notes, empty-batch rejection and exact retry; high/low documented sample indicators; clinical release restrictions; appointment create/reschedule/check-in/cancel; tenant contact editing; private attachment upload/download and access denial; valid invitation/recovery and token replay denial.
- Host/public boundaries: explicit two-property and two-clinic mappings, unknown hosts, selector tampering, cross-application paths, forwarded-host forgery, host-only session cookies, private document denial and website-scoped photographs. Managers retain all authorized properties in the organization; tenant realms remain bound to the assigned property.
- Restart: all logical rows across **85 tables per application** and **9 private Property attachments** retained byte-for-byte. No original local review database was reset or reseeded. Application tests used independent default-test database/source copies, including isolated PostgreSQL.
- Regression: **603 SQLite examples, 0 failures**; **609 PostgreSQL examples, 0 failures**, including existing concurrency and Inventory tests. The new website suite contains **18 examples**. Ruby **3.4.13**; eager loading passed; RuboCop **502 files, 0 offenses**; Brakeman **0 warnings** with the unchanged existing ignore file; importmap audit passed. `bundler-audit` was unavailable; no dependency-audit pass is claimed for it.
- Deployment: both optional Compose configurations parse successfully; the existing helper's opt-in `--websites` flag and unchanged default Inventory arguments passed a hermetic command test with Docker/curl mocked. This is not production startup or a VPS deployment. No production image was rebuilt, and `smart-suite:79ae084-ruby3.4.13` does not contain this work.
- No migrations, dependency changes, Inventory-specific source/test edits, live DNS changes or VPS operations were introduced. The pre-existing `db/schema.rb` ordering diff remains unstaged and outside the authorized commit.

### Screenshot counts in the review gallery

| Application | View | Desktop | Tablet | Mobile |
| --- | --- | ---: | ---: | ---: |
| company | public | 1 | 1 | 1 |
| property | public | 11 | 11 | 11 |
| property | manager | 68 | 60 | 60 |
| property | tenant | 22 | 22 | 22 |
| patient | public | 10 | 10 | 10 |
| patient | provider | 67 | 60 | 60 |
| patient | administrator | 38 | 32 | 32 |
| patient | patient | 23 | 23 | 23 |

### Consolidated findings

| Severity / status | Finding and disposition |
| --- | --- |
| Critical / resolved | Configured hostname realms now cover tenant selection and public invitation/recovery token lookup as well as authenticated workspaces. A focused pre-fix reproducer failed four cases; all 18 website cases and both full adapter suites pass after correction. |
| Blocking / resolved | Forwarded-host spoofing cannot select another assigned public website; correctly preserved proxy Host remains accepted. |
| Important / resolved | Updated workspace shells, property cards/tenant details, current/previous tenant tables, contextual actions, read-only tenant home/contact editing, dashboard actions and compact clinical history/forms. Fixed oversized search/filter controls. |
| Pending manual acceptance | All visual approval remains the user's decision. Some existing full-page forms, required financial/clinical safety fields and legacy/detail screens differ from prototype demonstration dialogs or have no exact mapped reference. They are identified in the gallery; not described as visually matched. |
| Deferred / not implemented | Anonymous inquiry submission, authoritative public unit-availability publication, public photograph management, general patient messaging, unsupported structured demographic/prevention fields, and unrestricted prototype profile/settings edits. Existing contact, release and authorization mechanisms remain in use. |
| Blocked for real publication | Actual public names, text, images, services, hours, contacts, canonical hosts and exact existing record IDs require operator approval/configuration. Fictional prototype information is not a production default. |
| Not verified | New production image, actual VPS, DNS, HTTPS, SMTP delivery, offsite recovery, load/capacity, exhaustive keyboard/accessibility testing and every possible workflow/state combination. |

### Evidence and manual access

Clean review package: `tmp/final-interface-review/evidence/`; gallery entry: `index.html`. It excludes databases, raw attachments, credentials and valid authentication tokens. Private task-local fixtures and preserved review copies remain in the parent directory. The retained Inventory gallery at `tmp/acceptance-review/index.html` was not regenerated.

Open the standalone gallery with a browser's File → Open command, or:

```bash
xdg-open "$PWD/tmp/final-interface-review/evidence/index.html"
```

The configured review instances run this normal checkout, with copies of the fictional databases:

| View | URL | Fictional account |
| --- | --- | --- |
| Property Manager | `http://springhouse.smartproperty.suite.localhost:3381/property/sign_in` | `manager-property-browser@example.org` |
| Property Tenant | `http://springhouse.smartproperty.suite.localhost:3381/property/tenant/sign_in` | `tenant-property-browser@example.org` |
| Patient Provider | `http://uzimahc.smartpatient.suite.localhost:3382/patient/sign_in` | `uat.physician@example.org` |
| Patient Administrator | same staff sign-in | `uat.administrator@example.org` |
| Patient Portal | `http://uzimahc.smartpatient.suite.localhost:3382/patient/portal/sign_in` | `uat.patient@example.org` |

Use the separately supplied existing review password; credentials are not written into the gallery or repository. Default native port-3001/3002 databases remain separate and unchanged.

Public review roots: `http://suite.localhost:3381`, `http://smartproperty.suite.localhost:3381`, `http://smartpatient.suite.localhost:3382`, `http://springhouse.smartproperty.suite.localhost:3381`, `http://cedargrove.smartproperty.suite.localhost:3381`, `http://uzimahc.smartpatient.suite.localhost:3382`, `http://lakeview.smartpatient.suite.localhost:3382`. Chrome resolves these loopback names without live DNS. Retained local restart helper: `python3 tmp/final-interface-review/restart_servers.py` (requires the task-local configuration/copies; does not seed/reset).

The [existing deployment runbook](../deploy/pilot/README.md#approved-public-websites-and-hostnames-optional-propertypatient-overlay), optional overlay, JSON examples and proxy example describe later operator deployment. No live deployment is authorized or performed.

## Blocking sign-in UAT reconciliation

Starting revision: `c7769af`. Reproduced the reported Turbo POST to
`http://localhost:3001/property/sign_in` in actual Chrome. The 422 response renders
**Invalid email or password**; it is not a CSRF exception. The normal 3001/3002
servers used `storage/property_development.sqlite3` and
`storage/patient_development.sqlite3`, without hostname mappings. Those databases
contain none of the five supplied fictional review accounts. The configured
3381/3382 servers use the preserved review copies, where those accounts exist.
The original request ID `8e82a41c-4e60-48f6-8eab-23e7ee94fdff` is not in the
retained logs, so its exact historical response cannot be independently recovered.

Tracing organization landing links, rendered form actions, Turbo POSTs and redirect
chains found no hostname/port change: all are same-origin on the intended hosts.
Compared with `6869d90`, the session controllers and relative form destinations are
unchanged. No authentication, password, permission, CSRF or cookie correction is
required or made. The confirmed local configuration mismatch is corrected with
`bin/review_property_patient`: explicit existing review data/configuration,
canonical ports 3381/3382, loopback binding and development-only checks. Missing
fixtures fail closed rather than creating an empty installation. The obsolete
3001/3002 processes were stopped after identification; their databases and
attachments remain preserved. Old bookmarks must be replaced with the documented
organization URLs; credentials and sessions are not forwarded across hosts.

Actual Chrome coverage: **15/15 role × viewport combinations PASS**, covering
public links, direct sign-in, valid/invalid credentials, error presentation,
refresh, authenticated navigation, denied workspace/record access, logout,
re-login, new tabs and fresh incognito sessions. Mobile uses a Chrome Android
user agent at 390×844; tablet is 768×1024 and desktop 1440×900. All successful
POSTs return **303**, followed by same-host redirects and final **200** workspaces;
invalid credentials return the expected **422**. Successful login console errors:
**0**. Existing localhost browser cookies do not authenticate the assigned hosts.
Browser-UI captures include the real Chrome address bar, without password-save
prompts. These tests exercise desktop Chrome emulation, not physical mobile devices.

Complete isolated regressions: **611 SQLite examples, 0 failures** and **617
PostgreSQL examples, 0 failures**, including existing Inventory/concurrency checks.
Focused website/launcher checks: **26 examples, 0 failures**. Changed Ruby files:
**3 inspected, 0 RuboCop offenses**. No security assertions were weakened and no
Inventory source or test files were changed. The unrelated schema diff remains
outside this correction. Normal and review database/attachment hashes matched
before and after the local process restart.

Sanitized evidence: `tmp/final-interface-review/evidence/authentication/index.html`,
linked from the existing screenshot gallery. The JSON matrix records actual form
URLs, POST destinations, statuses, redirects, final URLs and console errors without
passwords, cookies, CSRF tokens or request bodies. No deployment or production
configuration/security changes were made.
