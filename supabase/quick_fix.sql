-- =============================================================================
-- GatePass — QUICK FIX PATCH
-- Run this FIRST in the Supabase SQL Editor to make QR generation work.
-- It only ADDS missing columns (idempotent — safe to re-run).
-- For the full schema (RLS, new tables, retention), see migration.sql.
-- =============================================================================

-- 1. visitor_passes: columns the Flutter app writes/reads
ALTER TABLE visitor_passes
  ADD COLUMN IF NOT EXISTS valid_until  TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
  ADD COLUMN IF NOT EXISTS user_id      UUID;

-- 2. parking_slots: standard occupancy columns
ALTER TABLE parking_slots
  ADD COLUMN IF NOT EXISTS is_available BOOLEAN NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS user_id      UUID;

-- 3. profiles: make sure role + name exist for role-based routing
ALTER TABLE profiles
  ADD COLUMN IF NOT EXISTS role      TEXT NOT NULL DEFAULT 'resident',
  ADD COLUMN IF NOT EXISTS full_name TEXT;

-- 4. (Optional) index the pass_code so guard lookups are fast
CREATE INDEX IF NOT EXISTS visitor_passes_pass_code_idx
  ON visitor_passes (pass_code);

-- 5. Show current columns so you can verify (run separately if you like)
-- SELECT column_name, data_type FROM information_schema.columns
--   WHERE table_name = 'visitor_passes' ORDER BY ordinal_position;
