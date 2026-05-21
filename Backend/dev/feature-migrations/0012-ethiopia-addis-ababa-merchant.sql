-- =============================================================================
-- Ethiopia market — Addis Ababa merchant + operating city (Phase 2 seed)
-- =============================================================================
-- Creates the foundational merchant and operating-city rows for the Ethiopia
-- fork, on BOTH backends:
--   * BAP / rider-app          schema: atlas_app
--   * BPP / dynamic-offer-...  schema: atlas_driver_offer_bpp
--
-- Idempotent: every INSERT uses ON CONFLICT (id) DO NOTHING.
--
-- NOTE: in dev both schemas live in one Postgres database, so this file runs
-- as-is. If your prod deployment puts atlas_app and atlas_driver_offer_bpp in
-- SEPARATE databases, split this file at the "SECTION 2" marker and run each
-- half against its own database.
--
-- Fixed identifiers (referenced by later migrations / config) -----------------
--   BAP merchant         id : 4c3de90b-3f00-463d-b4de-681af1b0d6de  short_id ETHIOPIA
--   BPP merchant         id : 43ecfa3e-816a-476f-bdf6-8fdaa578cc28  short_id ETHIOPIA_PARTNER
--   BAP operating city   id : 8512dc9a-6e59-4881-abec-b4765a8fdd89
--   BPP operating city   id : 6324d18f-a571-4704-bdf8-143d474b5536
--
-- Every value containing "REPLACE_ME" is a deployment-specific placeholder and
-- MUST be filled in before this merchant can transact:
--   - Beckn network identifiers (bap_id, subscriber_id, unique_key_id)
--   - Beckn gateway / registry URLs
--   - signing keys
--   - the shared internal API key (BAP.driver_offer_api_key MUST equal
--     BPP.internal_api_key — keep them identical)
--   - the support phone number
--
-- Brand: short_ids use the placeholder "ETHIOPIA" / "ETHIOPIA_PARTNER" until a
-- brand name is chosen. Renaming a short_id later means updating every row that
-- references it (operating_city, drivers, riders, configs) — decide early.
--
-- Region/currency/language values match the shared-kernel Ethiopia additions:
--   country  = 'Ethiopia'   (Kernel.Types.Beckn.Country.Ethiopia)
--   state    = 'AddisAbaba' (Kernel.Types.Beckn.IndianState.AddisAbaba)
--   currency = 'ETB'        (Kernel.Types.Common.Currency.ETB)
--   language = 'ENGLISH'    (safe launch default; switch to 'AMHARIC' once the
--                            merchant_message templates are translated)
-- city is stored as the single-token id 'AddisAbaba' (matches the codebase
-- convention — 'Helsinki', 'Kochi'); the display name "Addis Ababa" belongs in
-- the frontend.
-- =============================================================================


-- =============================================================================
-- SECTION 1 — BAP / rider-app  (schema: atlas_app)
-- =============================================================================

INSERT INTO atlas_app.merchant (
  id, name, short_id, fallback_short_id, subscriber_id,
  bap_id, bap_unique_key_id,
  state, country, city, distance_unit,
  driver_offer_api_key, driver_offer_base_url, driver_offer_merchant_id,
  gateway_url, registry_url, signing_public_key, signature_expiry,
  kapture_disposition,
  fake_otp_mobile_numbers, destination_restriction, origin_restriction,
  aadhaar_key_expiry_time, aadhaar_verification_try_limit, minimum_driver_rates_count
) VALUES (
  '4c3de90b-3f00-463d-b4de-681af1b0d6de',
  'Ethiopia',
  'ETHIOPIA',
  'ETHIOPIA',
  '4c3de90b-3f00-463d-b4de-681af1b0d6de',  -- subscriber_id is char(36); reuse the merchant id
  'REPLACE_ME:beckn-bap-id',
  'REPLACE_ME:beckn-bap-unique-key-id',
  'AddisAbaba',
  'Ethiopia',
  'AddisAbaba',
  'Kilometer',
  'REPLACE_ME:shared-internal-api-key',     -- MUST equal atlas_driver_offer_bpp.merchant.internal_api_key
  'https://REPLACE-ME.bpp.example.et',
  '43ecfa3e-816a-476f-bdf6-8fdaa578cc28',   -- -> BPP merchant id
  'https://REPLACE-ME.gateway.example.et',
  'https://REPLACE-ME.registry.example.et',
  'REPLACE_ME:bap-signing-public-key',
  300,
  '',                                       -- kapture_disposition: Kapture CRM is India-only; leave empty
  '{}', '{}', '{}',
  300, 3, 5                                 -- aadhaar_* are India-only but NOT NULL; values are inert here
) ON CONFLICT (id) DO NOTHING;

INSERT INTO atlas_app.merchant_operating_city (
  id, merchant_id, merchant_short_id,
  city, state, country, lat, long, distance_unit,
  driver_offer_merchant_operating_city_id
) VALUES (
  '8512dc9a-6e59-4881-abec-b4765a8fdd89',
  '4c3de90b-3f00-463d-b4de-681af1b0d6de',
  'ETHIOPIA',
  'AddisAbaba',
  'AddisAbaba',
  'Ethiopia',
  9.0192,                                   -- Addis Ababa (Meskel Square area) — adjust to your hub
  38.7525,
  'Kilometer',
  '6324d18f-a571-4704-bdf8-143d474b5536'    -- -> BPP operating city id
) ON CONFLICT (id) DO NOTHING;


-- =============================================================================
-- SECTION 2 — BPP / dynamic-offer-driver-app  (schema: atlas_driver_offer_bpp)
-- =============================================================================

INSERT INTO atlas_driver_offer_bpp.merchant (
  id, name, short_id, subscriber_id,
  country, state, city,
  internal_api_key, registry_url, unique_key_id,
  status, verified, enabled,
  destination_restriction, origin_restriction
) VALUES (
  '43ecfa3e-816a-476f-bdf6-8fdaa578cc28',
  'Ethiopia',
  'ETHIOPIA_PARTNER',
  'REPLACE_ME:beckn-bpp-subscriber-id',
  'Ethiopia',
  'AddisAbaba',
  'AddisAbaba',
  'REPLACE_ME:shared-internal-api-key',     -- MUST equal atlas_app.merchant.driver_offer_api_key
  'https://REPLACE-ME.registry.example.et',
  'REPLACE_ME:beckn-bpp-unique-key-id',
  'APPROVED',                               -- merchant status enum — verify the constructor name
  true,
  true,
  '{}', '{}'
) ON CONFLICT (id) DO NOTHING;

INSERT INTO atlas_driver_offer_bpp.merchant_operating_city (
  id, merchant_id, merchant_short_id,
  city, state, country, currency, language,
  lat, lon, distance_unit, support_number
) VALUES (
  '6324d18f-a571-4704-bdf8-143d474b5536',
  '43ecfa3e-816a-476f-bdf6-8fdaa578cc28',
  'ETHIOPIA_PARTNER',
  'AddisAbaba',
  'AddisAbaba',
  'Ethiopia',
  'ETB',
  'ENGLISH',
  9.0192,
  38.7525,
  'Kilometer',
  '+251-REPLACE-ME'
) ON CONFLICT (id) DO NOTHING;


-- =============================================================================
-- REMAINING PHASE 2 WORK (not seeded here — each needs decisions/credentials)
-- =============================================================================
-- The merchant + city rows above are the foundation. Before the merchant can
-- actually serve rides, follow-up migrations must seed:
--
--   1. merchant_service_usage_config  (one row per operating city)
--        Which provider handles each operation: maps (Google), SMS/OTP gateway,
--        payment. Without this the merchant has no maps/SMS provider.
--
--   2. merchant_service_config        (one row per merchant + service_name)
--        The actual credentials/JSON for each provider above (Google Maps API
--        key, SMS gateway creds, payment keys). Needs real accounts.
--
--   3. transporter_config (BPP) + rider_config (BAP)
--        Per-city operational rules. Copy a baseline and adapt for Ethiopia.
--
--   4. fare_policy + fare_product
--        ETB fare slabs, base fare, per-km rate; VAT (15%) instead of GST.
--        Needs pricing decisions.
--
--   5. merchant_message templates
--        ~55 SMS/notification templates (currently ENGLISH).
--
-- The Helsinki feature-migrations (0001, 0005, 0007, 0010, 0011) are the
-- closest working templates for items 1-5.
-- =============================================================================
