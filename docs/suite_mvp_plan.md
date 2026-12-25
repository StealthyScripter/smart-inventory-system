> Current sequencing: the later suite-restoration clarification supersedes parallel delivery. Finish and verify Inventory, pause for approval, then Patient, pause again, then lightweight Property with only Property Manager and Tenant operational roles. Inventory's default is the public marketplace; `/apps/inventory` is optional product information. See the [Inventory gate](inventory_completion_register.md).

# Immediate release: ten basic modules

The delivery instruction of 23 December 2026 supersedes the earlier 139-feature release plan. Establish a working baseline in all three applications now. Reuse authentication, active business memberships, ERB layouts, CRUD and the existing inventory posting service. Preserve working marketplace and other functionality. Engineering, optimization and expansion follow this baseline.

| Module | Minimum working behavior | Entry point |
|---|---|---|
| 01 Account and business management | Register, sign in, select an active business, change its name; preserve existing membership permissions | Product-specific signup/login; `/business/edit` |
| 02 Product management | Create and edit simple products with a generated SKU and saved selling price | `/merchant/products` |
| 03 Stock management | Create a location; receive, issue, count and transfer whole units with atomic movement history | `/merchant/inventory` |
| 04 Sales management | Record a single-product sale, snapshot its price, deduct available units once and show history | `/merchant/sales` |
| 05 Property management | Create, list and edit a property name and address | `/property/properties` |
| 06 Tenant management | Register and edit a tenant's name, contact details, property and active status | `/property/tenants` |
| 07 Rent management | Manually record one calendar month's amount due and cumulative amount paid per tenant; display balance | `/property/rent_entries` |
| 08 Patient management | Register and edit a patient's name, optional birth date and phone | `/patient/patients` |
| 09 Appointment management | Schedule, reschedule, complete or cancel an appointment with a patient and named practitioner | `/patient/appointments` |
| 10 Consultation management | Record dated patient notes with the signed-in author; retain notes and enter corrections as new records | `/patient/consultations` |

The [existing traceability matrix](mvp_traceability.csv) retains all 187 source rows, including the original 139 selected features and 48 historical exclusions. `selection`, original acceptance references and historical audit evidence describe the original package. `release_module` and `delivery_priority` describe current delivery. New baseline evidence is separate from completion of the broader original requirements. Everything beyond these minimum workflows remains in the **post-MVP backlog**, including the advanced parts of a basic module. Nothing is permanently removed and no working feature is disabled solely because of priority.

The current baseline deliberately uses whole inventory units, one product per manual sale, directly entered monthly rent totals, a free-text practitioner and simple consultation notes. Automated billing, leases and units, appointment conflict policies, clinical coding, prescriptions, advanced reports and offline synchronization remain backlog work. The original AC scenarios continue to describe that later work rather than blocking the ten-module baseline.

The company SaaS page, three product landing pages, separate login paths and independent subdomain deployments remain part of delivery. Deploy the same source independently with separate databases, secrets and storage; do not link transactions across applications. See [developer setup](developer_guide.md#run-the-three-basic-applications) and [user workflows](user_guide.md#basic-property-and-patient-workflows). No new audit or multi-phase approval process is required for routine implementation.


## Patient-specific initial MVP extension

The subsequent Smart Patient instruction expands the patient baseline to include a clinic dashboard, individual patient profiles and historical patient information tracking with corrections, simple trends, CSV history and basic arithmetic calculations. It does not expand Inventory or Property scope or activate the broader clinical feature matrix. See the [patient completion register](patient_mvp_register.md), [patient user workflows](user_guide.md#smart-patient-initial-mvp) and [implementation notes](developer_guide.md#smart-patient-initial-mvp-implementation) for delivered behavior, tests and remaining verification limits.
