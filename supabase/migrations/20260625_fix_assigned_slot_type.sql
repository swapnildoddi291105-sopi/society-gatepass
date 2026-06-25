-- =============================================================================
-- GatePass — SCHEMA RECONCILIATION PATCH
-- -----------------------------------------------------------------------------
-- Fixes the runtime conflict between the Flutter app and the LIVE DB:
--   • visitor_passes.assigned_slot_id is UUID, but parking_slots.id is TEXT.
--     The guard terminal stores a TEXT slot name ("A1") into a UUID column →
--     Postgres cast error on every Authorize Entry / Exit.
--
-- Fix: drop the bad UUID column and recreate as TEXT so it matches
--      parking_slots.id. Idempotent & safe to re-run.
--
-- Run in Supabase SQL Editor.
-- =============================================================================

-- 1. visitor_passes.assigned_slot_id : UUID  →  TEXT
ALTER TABLE public.visitor_passes
  DROP COLUMN IF EXISTS assigned_slot_id;

ALTER TABLE public.visitor_passes
  ADD COLUMN IF NOT EXISTS assigned_slot_id TEXT;

-- 2. parking_slots.current_pass_id should hold the TEXT visitor_passes.id
--    (visitor_passes.id is TEXT in the live DB, not INT)
ALTER TABLE public.parking_slots
  DROP COLUMN IF EXISTS current_pass_id;

ALTER TABLE public.parking_slots
  ADD COLUMN IF NOT EXISTS current_pass_id TEXT;

-- 3. visit_logs.pass_id is TEXT (matches visitor_passes.id TEXT) — add FK-friendly index
CREATE INDEX IF NOT EXISTS visit_logs_pass_id_idx
  ON public.visit_logs (pass_id);

-- 4. Keep the pass_code lookup index fast (guard terminal searches by it)
CREATE INDEX IF NOT EXISTS visitor_passes_pass_code_idx
  ON public.visitor_passes (pass_code);

-- 5. Resident's own-passes lookup index (history screen filters by user_id)
CREATE INDEX IF NOT EXISTS visitor_passes_user_id_idx
  ON public.visitor_passes (user_id);

-- 6. Verify
-- SELECT column_name, data_type FROM information_schema.columns
--   WHERE table_name = 'visitor_passes' AND column_name = 'assigned_slot_id';
