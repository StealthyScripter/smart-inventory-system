# Disaster Recovery

## Failure Scenarios

- Application deploy failure.
- Database file corruption or accidental deletion.
- Active Storage media loss.
- Background job queue failure.
- Mail delivery outage.
- Compromised credentials.

## Restore Steps

1. Stop write traffic if data integrity is uncertain.
2. Identify the last known good code tag and backup set.
3. Restore database files and Active Storage files from matching backups.
4. Boot the application in maintenance or staging mode.
5. Run migrations only when required by the restored code version.
6. Verify login, catalog, merchant dashboards, orders, bookings, media, and admin pages.
7. Reopen traffic and monitor errors.

## Incident Response Checklist

- Record incident start time and affected systems.
- Assign incident owner.
- Preserve logs and failed artifacts.
- Rotate exposed secrets.
- Communicate customer or merchant impact.
- Document root cause and prevention actions.

## Frozen MVP verification and operator recovery

Local fictional SQLite restoration was rehearsed independently for Inventory, Patient and Property: use the SQLite online backup API (not a raw copy of a live WAL database), pause writers for the matching attachment snapshot, and back up the actual Active Storage keys referenced by that database. Restore database and matching key hierarchy into empty isolated paths; preserve the same code/configuration/required secrets and protect backup access. Never restore by reseeding or schema loading over existing records.

Verify integrity/foreign keys, every table's content, history triggers and attachment checksums; boot a fresh process, sign in, retrieve authorized records and download a private lease through its normal scoped route. The correction rehearsal passed 76 tables for each product and seven attachment contents. Test artifacts/manifests are ignored under `tmp/uat-corrections/`. This local exercise does not certify offsite retention, S3 or PostgreSQL logical dump/restore. Those remain pre-production operational checks.

Inventory has no self-service password recovery UI. A separately authorized operator must verify identity outside the application, select the correct independent installation and immutable user identifier, then use the existing `User` password/confirmation validation inside a transaction and append an `AuditLog` event with the operator/incident reference. Do not record password/digest in audit details, logs or reports; do not reset roles, memberships or another app's credentials. Deliver a randomly generated temporary credential through an approved private channel. The credential-bound session correction invalidates old signed sessions on the next request. Confirm the old credential fails, the new one works and access/memberships remain unchanged. This is an operator procedure, not a new public reset endpoint. Patient/Property keep their existing bounded recovery links; production mail delivery remains unverified.
