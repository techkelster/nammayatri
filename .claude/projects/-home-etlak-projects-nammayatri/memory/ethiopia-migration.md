---
name: ethiopia-migration
description: User's goal to fork/rebrand nammayatri for the Ethiopian ride-hailing market
metadata:
  type: project
---

The user wants to fork-and-rebrand nammayatri as a standalone Ethiopia-only
ride-hailing product (decided 2026-05-21). A full migration plan was written to
`ETHIOPIA_MIGRATION_PLAN.md` in the project root.

Key facts established:
- Platform is already multi-merchant/multi-city; most regional behaviour is DB config.
- `mobility-core` (the `Kernel.*` namespace: `Currency`, `Language`, `IndianState`)
  is an EXTERNAL package, not in this repo — must be forked to add ETB, Ethiopian
  languages, and Ethiopian regions. It's the dependency keystone.
- Payment is the critical path: Juspay/UPI must be replaced with Telebirr, M-Pesa
  Ethiopia, CBE Birr, cash — none integrated yet, all partner-gated.
- Repo license is AGPL-3.0 — fork must stay open source.

Progress (as of 2026-05-21):
- `techkelster/nammayatri` (this repo) and `techkelster/shared-kernel` are forked.
  Both have an `ethiopia-migration` branch.
- Phase 1 shared-kernel changes DONE & pushed: added `ETB` currency, `AMHARIC`/
  `OROMO`/`TIGRINYA` languages, `Ethiopia` country, and Ethiopian regions
  (`AddisAbaba`/`DireDawa`/`Oromia`/`Amhara`/`Tigray`/`Sidama`) — branch
  `ethiopia-migration`, commit `ae756821`. Local clone at `/home/etlak/projects/shared-kernel`.
- nammayatri `flake.nix` repointed to the fork; `flake.lock` NOT yet updated
  (nix unavailable in Claude's shell — user must run `nix flake update shared-kernel`).
- Fixed a runtime ETB bug in `Plan.hs` (`convertPlanToPlanEntity` currency case).
- Phase 2 started: created `Backend/dev/feature-migrations/0012-ethiopia-addis-ababa-merchant.sql`
  — idempotent seed for the Ethiopia merchant + Addis Ababa operating city on
  both schemas (atlas_app + atlas_driver_offer_bpp). Has REPLACE_ME placeholders
  for Beckn IDs/URLs/keys. Still TODO: merchant_service_(usage_)config,
  transporter_config/rider_config, fare_policy, merchant_message templates.

**Why:** Defines the long-term direction of work in this repo for this user.
**How to apply:** Treat Ethiopia-localization tasks as part of this effort; consult
the plan doc. Next: update flake.lock + `cabal build all` to surface remaining
incomplete-pattern fixes, then Phase 2 (Addis Ababa merchant/city seeding).
