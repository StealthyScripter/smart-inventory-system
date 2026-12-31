# Pilot security remediation boundaries

The feature baseline is `bcfad035bd94fbbd5db10ed2e026bc688edf9868`; the previous
production release is `52c03af0d0d437a1361fcf1500f78d2214f0ae83`.
Its images, package and acceptance evidence remain preserved, along with the
`6d86bc5873655960626a7dda93cd8f91ad691277` security release at
`tmp/v1-security-release/package/`. The compatible follow-up's immutable image
identities, finding register and actual verification results belong to
`tmp/v1-security-followup/package/`, outside Git. Public deployment requires
the operator's explicit residual-risk decision. No VPS work or push is authorized.

## Supported, limited changes

- Pin the existing Ruby 3.4.13 Trixie base by official digest; retain existing gem versions.
  Ruby 3.4.13 already includes the upstream November security fixes. Newer major
  Ruby versions and non-security gem feature updates are outside this phase.
- Keep Nokogiri's existing 1.19.8 Ruby API and normal workstation platform choices.
  In production, use its documented source/system-library build with official,
  checksum-pinned libxml2 2.15.4 and libxslt 1.1.45. Add only its required
  mini_portile2 source-build dependency. Native library changes address the
  advisory mappings in `deploy/pilot/native-libraries.json`; record any remaining
  native advisories separately from OS-package scanner totals. Retain licenses.
- Exclude libvips and the system SQLite CLI from the Rails runtime. There are no
  application blob variant/preview calls and `image_processing` is not installed.
  Original uploads/downloads, Ruby SQLite support and existing exports remain.
- Derive PostgreSQL from the exact existing 17.12 Bookworm image. Remove unused
  GPG tooling and its SQLite dependency. Start as the existing postgres UID, so
  gosu is unnecessary. Retain APT/gpgv signature verification, server/client
  binaries, libc/ICU, locales, SCRAM settings and the standard entrypoint.
- Back up with the existing database image before a controlled image switch.
  Missing images and failed readiness must stop the operation without continuing
  migrations or marking incomplete backups complete.

See the existing [operator handbook](../deploy/pilot/README.md) for the single
deployment entry point, source-build flags, image loading and recovery commands.
No application source, authorization definition, navigation or migration changes
are part of these packaging measures.

## Compatible follow-up — 31 December 2026

The operator selected vendor-supported builds and retained unpatched blockers;
custom-maintained PostgreSQL/libc builds or upstream backports are not authorized.
Fresh signed-repository checks found no available upgrades for either existing
runtime. Do not describe vendor-unfixed findings as patched.

Curl is used inside the application image only by its old health check. Replace
that check with Ruby's existing Net::HTTP and remove curl's unused dependency
chain. Preserve the fixed loopback target, configured Host, timeouts and nonzero
failure result. Host-side deployment curl is unchanged. Test valid and invalid
HTTP responses, missing configuration, proxy isolation and native gem loading.

Do not force-purge the Rails system SQLite library: Debian util-linux pre-depends
on liblastlog2-2, which requires libsqlite3-0. Removing that essential dependency
would create an unsupported runtime. Production still uses PostgreSQL and the
Ruby SQLite gem's separate bundled library remains unchanged.

## Findings must retain evidence

CVE-2026-146838 concerns CP1255 wide-character conversion and the yi_US locale,
not every libc operation. Record installed/active locales and database locale
settings. Absent triggering configuration reduces exposure but does not patch
glibc or constitute automatic risk acceptance.

PostgreSQL still links system libxml2 for SQL/XML. No application SQL/XML workflow
is implemented, but private networking and SCRAM do not make a vulnerable library
safe against compromised SQL access. Stable Debian's status and supported fix
availability must be recorded for each advisory. Do not mix unstable packages,
switch libc/collation providers or disable SQL functions without separate review.

Native libraries embedded in gems require their own inventory. Record loaded
libxml2/libxslt, libpq, SQLite, OpenSSL and libyaml versions; a clean locked-gem
audit alone is not proof that every native component is unaffected. Any native
advisory not conclusively covered by a vendor patch remains unresolved or not
verified in the register, including findings not emitted by the OS scanner.

The two inherited Brakeman hardcoded-secret warnings identify the strings
`STRIPE_SECRET_KEY` and `STRIPE_WEBHOOK_SECRET`, used as environment-variable
names. Actual values are obtained through ENV; neither string is a credential.
Keep the raw warnings and source evidence. Do not add suppressions, payment
processing or changes to this existing provider behavior.

Changes to a locale/base distribution or custom native-library build that require
collation/index repair, application changes or a disruptive runtime strategy need
separate approval. All residual critical/high decisions remain with the operator.
Actual VPS, DNS, public HTTPS, SMTP and offsite recovery stay Not Verified.
