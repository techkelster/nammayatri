# Ethiopia Migration Plan — Fork & Rebrand of Nammayatri

> **Goal:** Fork the nammayatri platform into a standalone, rebranded Ethiopia-only
> ride-hailing product. This document is a planning artifact — no code has been changed.
>
> **Approach chosen:** Fork-and-rebrand standalone (separate Ethiopia deployment,
> stripped of India-specific assumptions, rebranded).
>
> **Date:** 2026-05-21

---

## 1. Executive Summary

Nammayatri is **already a multi-merchant, multi-city platform**. Regional behaviour
(maps provider, SMS gateway, fares, language, distance units) is overwhelmingly
**database-driven** via `merchant`, `merchant_operating_city`, `merchant_service_config`
and `merchant_service_usage_config`. This makes Ethiopia adaptation far closer to a
**configuration + targeted-integration** effort than a rewrite.

Three things genuinely require code:

1. **`mobility-core` is an external dependency** — the `Kernel.*` namespace, which
   defines `Currency`, `Language` and `IndianState`, is **not in this repo**. It must
   be **forked** to add `ETB`, Ethiopian languages, and Ethiopian regions.
2. **Payment integrations** — India runs on Juspay/UPI. Ethiopia runs on **Telebirr**,
   **M-Pesa Ethiopia**, **CBE Birr** and cash. These integrations do not exist and must
   be built behind the existing payment abstraction.
3. **Rebranding** — names, IDs, URLs, contact details, app store identities, and
   translations across the PureScript frontend and Android assets.

Everything else (maps, SMS provider selection, fare policy, distance units, languages
at the data layer) is configuration.

> **License note:** This repo is **AGPL-3.0**. A fork — including any
> network-accessible service built from it — must remain AGPL-3.0 and publish source.
> Confirm the `mobility-core` license separately before forking it.

---

## 2. Repository & Dependency Landscape

| Component | Location | Tech | Action |
|-----------|----------|------|--------|
| Backend services | `Backend/app/*` | Haskell | Fork |
| Shared backend libs | `Backend/lib/*` | Haskell | Fork |
| **mobility-core (`Kernel.*`)** | **External package** (pulled via cabal/nix) | Haskell | **Fork — keystone change** |
| Customer app | `Frontend/ui-customer/` | PureScript / Spago | Fork + rebrand |
| Driver app | `Frontend/ui-driver/` | PureScript / Spago | Fork + rebrand |
| Shared UI | `Frontend/ui-common/` | PureScript | Fork |
| Native Android | `Frontend/android-native/` | Kotlin/Java + Juspay SDK | Fork + rebrand |
| Translations | `crowdin.yml`, `crowdinTranslationGenerator.py` | Crowdin | Add Ethiopian locales |

**Dependency-graph keystone:** `mobility-core` is referenced as `"mobility-core"` in
every `.cabal` file. After forking it, repoint `flake.nix` / `flake.lock` (and any
cabal source-package pin) at your fork. **Do this first** — currency, language, and
region changes all depend on it.

---

## 3. Phased Plan

Estimates assume a small team (≈2 backend, 1 frontend, 1 DevOps, plus part-time
product/legal). They are engineering estimates only — regulatory timelines are
separate and often dominate.

### Phase 0 — Fork & Infrastructure (≈1–2 weeks)

- [ ] Fork `nammayatri` and `mobility-core` into your own org under AGPL-3.0.
- [ ] Repoint `flake.nix`/`flake.lock` and cabal pins at the `mobility-core` fork.
- [ ] Stand up infrastructure in/near Ethiopia (PostgreSQL `atlas_app` +
      `atlas_driver_offer_bpp`, Redis, Kafka). Consider **data-residency** rules —
      Ethiopia is tightening data-localization expectations.
- [ ] Confirm `cabal build all` succeeds against the forked `mobility-core`.
- [ ] Set up CI and a staging environment.

### Phase 1 — Core Localization in `mobility-core` (≈2–3 weeks)

These are the changes inside the **forked `mobility-core`**:

- [ ] **Currency:** add `ETB` to the `Currency` enum (`Kernel.Types.Common`). Subunit
      is *santim* (1/100). Review formatting/symbol (`Br` / `ብር`).
- [ ] **Language:** add to the `Language` enum (`Kernel.External.Types.Language`):
      `AMHARIC`, `AFAAN_OROMO`, `TIGRINYA`, `SOMALI` (keep `ENGLISH`). All are
      left-to-right; no RTL work, but verify Ge'ez-script font rendering on mobile.
- [ ] **Region/State:** `MerchantOperatingCity.state` is typed `IndianState`. Two
      options:
      - *Minimal:* add Ethiopian regions to that enum and rename it generically.
      - *Clean (recommended for a fork):* introduce an `EthiopianRegion` type
        (Addis Ababa, Oromia, Amhara, Tigray, Sidama, etc.) and switch the field.
- [ ] **Country:** ensure `Country` (in `Kernel.Types.Beckn.Context`) includes Ethiopia.
- [ ] Rebuild and confirm the whole backend compiles (`-Werror` is on).

In the **backend repo** after the `mobility-core` bump:

- [ ] Replace the ~20 `fromMaybe INR` fallbacks in storage queries (e.g.
      `Storage/Queries/FarePolicy.hs`, `Storage/Queries/Quote.hs`, generated
      `OrphanInstances/MerchantOperatingCity.hs`) with `ETB` — or make the default
      a deployment config rather than a literal.
- [ ] Review INR-specific rounding in
      `Backend/app/provider-platform/dynamic-offer-driver-app/Main/src/SharedLogic/DriverFee.hs`
      (`roundToHalf INR …`) and add an `ETB` rounding rule.

### Phase 2 — Backend Data & Merchant Configuration (≈2 weeks)

All DB-config-driven; mostly SQL seeding under `Backend/dev/migrations/`,
`feature-migrations/`, `ddl-migrations/`.

- [ ] Create the Ethiopia `merchant` record and `merchant_operating_city` rows for
      launch cities: **Addis Ababa** first, then Dire Dawa, Adama, Bahir Dar,
      Hawassa, Mekelle, etc. Set `currency = ETB`, `language`, `distanceUnit = Kilometer`,
      `country`, `state/region`, `location` (lat/long), geofences.
- [ ] Seed `merchant_service_config` (provider credentials) and
      `merchant_service_usage_config` (which provider for each operation).
- [ ] Configure `FarePolicy` per city — fare slabs in ETB, service charge,
      platform fee. **Replace GST (`sgst`/`cgst`) with Ethiopian VAT (15%)** via the
      `vatChargeConfig` / `FareChargeConfig` mechanism.
- [ ] Populate the `merchant_message` table (~55 templates) for the chosen languages.

### Phase 3 — Payment Integrations (≈4–8 weeks — the critical path)

The payment layer *is* abstracted (`Tools/Payment.hs`, `MerchantServiceConfig`,
`runWithServiceConfigAndServiceName`), but no Ethiopian integrations exist.

- [ ] **Telebirr** (Ethio Telecom mobile money — dominant; ~50M+ users). Build a
      payment-service implementation behind the existing `PaymentServiceType` abstraction.
- [ ] **M-Pesa Ethiopia** (Safaricom Ethiopia).
- [ ] **CBE Birr** (Commercial Bank of Ethiopia) — optional, depending on priority.
- [ ] **Cash** — already supported via `MerchantPaymentMethod`; ensure it is the
      default/prominent option (cash remains dominant in Ethiopia).
- [ ] Wire each provider into `merchant_service_config` and update
      `getPaymentServiceByType` so ride-booking defaults to an Ethiopian provider
      instead of `PaytmEDC`/Stripe.
- [ ] Driver payouts/settlement: confirm the payout path supports an Ethiopian rail.

> This phase has the most unknowns. Each provider requires a partnership/merchant
> account, sandbox access, and API docs. **Start partner conversations in Phase 0.**

### Phase 4 — Maps & SMS (≈1 week)

- [ ] **Maps:** `merchant_service_usage_config` already selects the provider per
      operation. Google Maps covers Ethiopia well. If using **OSRM**, load Ethiopian
      OpenStreetMap extracts and stand up routing/snap-to-road infra.
- [ ] **SMS/OTP:** provider is fully merchant-configurable. Pick an Ethiopian-reachable
      gateway (Ethio Telecom bulk SMS, or an international aggregator such as Infobip/
      Twilio with `+251` reach) and add it to `merchant_service_config`. Verify OTP
      deliverability on Ethio Telecom and Safaricom Ethiopia networks.
- [ ] Phone format: `+251` + 9-digit subscriber number. Country-code handling is
      already parameterized (no hardcoded `+91`); validate input masks.

### Phase 5 — Rebranding (≈2–3 weeks)

- [ ] **Frontend config:** `Frontend/ui-customer/src/MerchantConfigs/DefaultConfig.purs`
      — app name, share text, domain URLs (`nammayatri.in`), app IDs
      (`in.juspay.nammayatri`), safety/support phone. The file already supports
      branded variants (YatriSathi/Durgapur) — model the Ethiopia brand the same way.
- [ ] **Android assets:** `Frontend/android-native/app/src/.../config.json` — client
      IDs, asset URLs, package names.
- [ ] **Backend contacts:** support email in
      `Backend/.../Beckn/ACL/IGM/Issue.hs` and per-merchant `IGMConfig` rows.
- [ ] **App store identity:** new package names, icons, splash, store listings for
      customer and driver apps.
- [ ] **Translations:** extend `crowdin.yml` + `crowdinTranslationGenerator.py` with
      Amharic and other locales; translate all UI strings and the `merchant_message`
      templates.

### Phase 6 — Regulatory, Compliance & Localization Polish (parallel, ≈ongoing)

- [ ] **Licensing:** Ethiopia regulates ride-hailing (Ministry of Transport / city
      transport authorities). Existing operators: Ride, Feres, ZayRide, SETA. Secure
      the operating permit before launch.
- [ ] **Tax:** VAT registration; ensure invoices/receipts meet Ethiopian requirements.
- [ ] **KYC:** driver onboarding documents — Ethiopian driving licence, vehicle
      libre (registration), insurance. Adapt the driver-onboarding document checks.
- [ ] **Ethiopian calendar:** Ethiopia uses a 13-month calendar ~7–8 years offset
      from Gregorian. Backend is UTC-safe; decide whether the **frontend** displays
      Ethiopian or Gregorian dates. Timezone is **EAT (UTC+3), no DST**.
- [ ] **Currency volatility:** ETB was floated in 2024 and moves. Avoid USD-pegged
      fares; keep pricing in ETB and easily reconfigurable.
- [ ] **Data protection:** align with Ethiopia's data-protection direction (consent,
      residency).

### Phase 7 — Testing & Rollout (≈2–3 weeks)

- [ ] Run the integration-test framework against the Ethiopia config (config-sync,
      mock servers — see `.cursor/docs/17-testing-framework.md`).
- [ ] End-to-end BECKN flow test: `search → on_search → … → on_confirm` with ETB.
- [ ] Payment sandbox tests for each Ethiopian provider.
- [ ] OTP delivery tests on real Ethiopian SIMs.
- [ ] Closed pilot in one Addis Ababa zone → expand.

---

## 4. Difficulty Summary

| Area | Difficulty | Notes |
|------|-----------|-------|
| Maps / routing | **Very low** | Pure config; Google Maps covers Ethiopia |
| SMS / OTP provider | **Low** | Config-driven; need an Ethiopian gateway account |
| Distance units | **Very low** | Per-city `distanceUnit` field |
| Languages (data layer) | **Low–Med** | Per-city; ~55 message templates to translate |
| Currency (ETB) | **Medium** | `mobility-core` enum + ~20 INR fallbacks + rounding |
| Fares / VAT | **Medium** | Config-driven; map GST→VAT |
| Region type (`IndianState`) | **Medium** | `mobility-core` type change |
| Rebranding | **Medium** | Many touchpoints; platform supports variants |
| **Payment integrations** | **High** | Telebirr/M-Pesa/CBE Birr must be built; partner-gated |
| Regulatory / licensing | **High (non-eng)** | External dependency; start early |

---

## 5. Critical-Path Risks

1. **Payment partnerships** — Telebirr/M-Pesa onboarding is partner- and contract-gated.
   This, not code, will likely set the launch date. Start in Phase 0.
2. **`mobility-core` fork drift** — once forked, you own merges from upstream. Keep the
   fork minimal and well-documented.
3. **Regulatory approval** — operating permits can take months; run in parallel.
4. **AGPL-3.0 obligations** — the fork and any hosted service must publish source.
5. **OTP deliverability** — verify on Ethio Telecom *and* Safaricom Ethiopia early;
   SMS routing into Ethiopia can be unreliable via some aggregators.

---

## 6. Recommended First Steps

1. Fork `nammayatri` + `mobility-core`; get `cabal build all` green against the fork.
2. In parallel (non-engineering): open Telebirr/M-Pesa partner conversations and
   start the transport-authority licensing process.
3. Land the Phase 1 `mobility-core` changes (ETB, languages, region type) as the
   foundation everything else builds on.
4. Stand up an Addis Ababa `merchant_operating_city` in staging and run an
   end-to-end ride flow in ETB with cash payment — the fastest proof the fork works.
