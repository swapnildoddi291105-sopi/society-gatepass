-- =============================================================================
-- GatePass — CRITICAL SUPABASE SETUP GUIDE
-- =============================================================================
-- Run each numbered block in the Supabase SQL Editor (https://supabase.com/dashboard → SQL Editor).
-- Blocks are idempotent (safe to re-run).

-- ─── 1. Fix assigned_slot_id type (UUID → TEXT) ─────────────────────────────
ALTER TABLE public.visitor_passes DROP COLUMN IF EXISTS assigned_slot_id;
ALTER TABLE public.visitor_passes ADD COLUMN IF NOT EXISTS assigned_slot_id TEXT;
ALTER TABLE public.parking_slots DROP COLUMN IF EXISTS current_pass_id;
ALTER TABLE public.parking_slots ADD COLUMN IF NOT EXISTS current_pass_id TEXT;

-- ─── 2. Add security role to parking_slots UPDATE policy ────────────────────
-- Without this, guards CANNOT flip is_available — the guard terminal silently fails.
DROP POLICY IF EXISTS "slots_update_admin_only" ON parking_slots;
CREATE POLICY "slots_update_admin_or_security" ON parking_slots FOR UPDATE
  USING (EXISTS (
    SELECT 1 FROM public.profiles
    WHERE public.profiles.id = auth.uid()
      AND public.profiles.role IN ('admin', 'security')
  ));

-- ─── 3. Allow users to INSERT their own profile (safety net if trigger misses) ──
CREATE POLICY "profiles_insert_own" ON public.profiles FOR INSERT
  WITH CHECK (id = auth.uid());

-- ─── 4. Add security role to parking_slots UPDATE policy ────────────────────

-- ─── 5. pg_cron: auto-expire stale passes every 5 minutes ───────────────────
-- Enable pg_cron extension first:
-- Dashboard → Database → Extensions → enable "pg_cron"
-- Then run:
SELECT cron.schedule(
  'invalidate-stale-passes',
  '*/5 * * * *',
  $$
    UPDATE public.visitor_passes
    SET status = 'expired'
    WHERE status = 'active' AND valid_until < now();
  $$
);

-- ─── 6. Performance indexes ────────────────────────────────────────────────
CREATE INDEX IF NOT EXISTS visitor_passes_pass_code_idx ON public.visitor_passes (pass_code);
CREATE INDEX IF NOT EXISTS visitor_passes_user_id_idx ON public.visitor_passes (user_id);
CREATE INDEX IF NOT EXISTS visit_logs_pass_id_idx ON public.visit_logs (pass_id);
