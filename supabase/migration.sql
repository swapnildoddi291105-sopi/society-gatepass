-- =============================================================================
-- GatePass — Full Database Migration
-- Run this in the Supabase SQL Editor.
-- It creates enums, updates existing tables, creates new tables,
-- adds RLS policies, and sets up a 6-month data-retention job.
-- =============================================================================

-- ─── 1. ENUMS ─────────────────────────────────────────────────────────────────

CREATE TYPE user_role AS ENUM ('resident', 'security', 'admin');
CREATE TYPE pass_status AS ENUM ('active', 'used', 'checked_out', 'expired', 'cancelled', 'denied');
CREATE TYPE pass_creator_role AS ENUM ('resident', 'security');
CREATE TYPE slot_type AS ENUM ('visitor', 'resident');
CREATE TYPE waitlist_status AS ENUM ('waiting', 'assigned', 'cancelled');
CREATE TYPE notification_type AS ENUM (
  'visitor_entered',
  'visitor_exited',
  'visitor_overstayed',
  'parking_full',
  'parking_reminder',
  'daily_summary'
);
CREATE TYPE entry_method AS ENUM ('qr_scan', 'manual_code', 'walk_in');
CREATE TYPE exit_method AS ENUM ('qr_scan', 'manual');

-- ─── 2. SOCIETIES (new) ────────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS societies (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name        TEXT NOT NULL,
  address     TEXT,
  total_visitor_slots INTEGER NOT NULL DEFAULT 10,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ─── 3. PROFILES (alter existing) ──────────────────────────────────────────────

ALTER TABLE profiles
  ADD COLUMN IF NOT EXISTS full_name     TEXT,
  ADD COLUMN IF NOT EXISTS phone         TEXT,
  ADD COLUMN IF NOT EXISTS flat_number   TEXT,
  ADD COLUMN IF NOT EXISTS tower         TEXT,
  ADD COLUMN IF NOT EXISTS society_id    UUID REFERENCES societies(id),
  ADD COLUMN IF NOT EXISTS is_active     BOOLEAN NOT NULL DEFAULT true;

-- Cast role column to proper enum (safe cast — re-runs are idempotent via DO block)
DO $$
BEGIN
  ALTER TABLE profiles ALTER COLUMN role TYPE user_role USING role::user_role;
EXCEPTION WHEN others THEN NULL;
END $$;

-- ─── 4. PARKING SLOTS (alter existing) ────────────────────────────────────────

ALTER TABLE parking_slots
  ADD COLUMN IF NOT EXISTS society_id       UUID REFERENCES societies(id),
  ADD COLUMN IF NOT EXISTS slot_number      TEXT,
  ADD COLUMN IF NOT EXISTS slot_type        slot_type NOT NULL DEFAULT 'visitor',
  ADD COLUMN IF NOT EXISTS current_pass_id   UUID;

-- ─── 5. VISITOR PASSES (alter existing) ───────────────────────────────────────

ALTER TABLE visitor_passes
  ADD COLUMN IF NOT EXISTS created_by       UUID REFERENCES profiles(id),
  ADD COLUMN IF NOT EXISTS created_by_role  pass_creator_role NOT NULL DEFAULT 'resident',
  ADD COLUMN IF NOT EXISTS is_walk_in       BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS visitor_phone    TEXT,
  ADD COLUMN IF NOT EXISTS vehicle_number   TEXT,
  ADD COLUMN IF NOT EXISTS photo_url        TEXT,
  ADD COLUMN IF NOT EXISTS qr_token         UUID UNIQUE DEFAULT gen_random_uuid(),
  ADD COLUMN IF NOT EXISTS host_resident_id UUID REFERENCES profiles(id),
  ADD COLUMN IF NOT EXISTS parking_valid_until TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS assigned_slot_id UUID;

-- Cast status to enum
DO $$
BEGIN
  ALTER TABLE visitor_passes ALTER COLUMN status TYPE pass_status USING status::pass_status;
EXCEPTION WHEN others THEN NULL;
END $$;

-- ─── 6. VISIT LOGS (alter existing) ──────────────────────────────────────────

ALTER TABLE visit_logs
  ADD COLUMN IF NOT EXISTS entry_method      entry_method,
  ADD COLUMN IF NOT EXISTS exit_method       exit_method,
  ADD COLUMN IF NOT EXISTS exit_guard_id     UUID REFERENCES profiles(id),
  ADD COLUMN IF NOT EXISTS is_overstay       BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS overstay_alert_sent BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS overridden        BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS overridden_by     UUID REFERENCES profiles(id),
  ADD COLUMN IF NOT EXISTS notes             TEXT;

-- ─── 7. PARKING WAITLIST (new) ─────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS parking_waitlist (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  pass_id     UUID NOT NULL REFERENCES visitor_passes(id) ON DELETE CASCADE,
  society_id  UUID REFERENCES societies(id),
  position    INTEGER NOT NULL,
  status      waitlist_status NOT NULL DEFAULT 'waiting',
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ─── 8. NOTIFICATIONS (new) ────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS notifications (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  recipient_id UUID REFERENCES profiles(id),
  role        user_role NOT NULL,
  type        notification_type NOT NULL,
  title       TEXT NOT NULL,
  body        TEXT,
  pass_id     UUID REFERENCES visitor_passes(id),
  is_read     BOOLEAN NOT NULL DEFAULT false,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- =============================================================================
-- 9. ROW-LEVEL SECURITY
-- =============================================================================

-- Enable RLS on every table
ALTER TABLE societies ENABLE ROW LEVEL SECURITY;
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE parking_slots ENABLE ROW LEVEL SECURITY;
ALTER TABLE visitor_passes ENABLE ROW LEVEL SECURITY;
ALTER TABLE visit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE parking_waitlist ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;

-- Helper: allow super admins full access
CREATE POLICY "admins_full_access_societies"
  ON societies FOR ALL
  USING (
    EXISTS (SELECT 1 FROM profiles WHERE profiles.id = auth.uid() AND profiles.role = 'admin')
  );

-- ── profiles ───────────────────────────────────────────────────────────────────

CREATE POLICY "profiles_select_own"
  ON profiles FOR SELECT
  USING (id = auth.uid());

CREATE POLICY "profiles_update_own"
  ON profiles FOR UPDATE
  USING (id = auth.uid());

CREATE POLICY "admins_select_profiles"
  ON profiles FOR SELECT
  USING (
    EXISTS (SELECT 1 FROM profiles WHERE profiles.id = auth.uid() AND profiles.role = 'admin')
  );

-- ── parking_slots ──────────────────────────────────────────────────────────────

CREATE POLICY "slots_select_all_roles"
  ON parking_slots FOR SELECT
  USING (
    EXISTS (SELECT 1 FROM profiles WHERE profiles.id = auth.uid())
  );

CREATE POLICY "slots_update_admin_only"
  ON parking_slots FOR UPDATE
  USING (
    EXISTS (SELECT 1 FROM profiles WHERE profiles.id = auth.uid() AND profiles.role = 'admin')
  );

-- ── visitor_passes ─────────────────────────────────────────────────────────────

-- Residents see only their own passes
CREATE POLICY "passes_select_own"
  ON visitor_passes FOR SELECT
  USING (
    host_resident_id = auth.uid() OR user_id = auth.uid()
  );

-- Security sees all active passes
CREATE POLICY "passes_select_security"
  ON visitor_passes FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid() AND profiles.role = 'security'
    )
  );

-- Admin sees everything
CREATE POLICY "passes_select_admin"
  ON visitor_passes FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid() AND profiles.role = 'admin'
    )
  );

-- Residents can create passes
CREATE POLICY "passes_insert_resident"
  ON visitor_passes FOR INSERT
  WITH CHECK (
    created_by = auth.uid()
    AND (created_by_role = 'resident')
  );

-- Security can create walk-in passes
CREATE POLICY "passes_insert_security"
  ON visitor_passes FOR INSERT
  WITH CHECK (
    created_by = auth.uid()
    AND (created_by_role = 'security')
  );

-- Owner or security can update
CREATE POLICY "passes_update_owner_or_security"
  ON visitor_passes FOR UPDATE
  USING (
    user_id = auth.uid()
    OR host_resident_id = auth.uid()
    OR EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid() AND profiles.role IN ('security', 'admin')
    )
  );

-- ── visit_logs ────────────────────────────────────────────────────────────────

CREATE POLICY "logs_select_resident"
  ON visit_logs FOR SELECT
  USING (
    pass_id IN (
      SELECT id FROM visitor_passes
      WHERE host_resident_id = auth.uid() OR user_id = auth.uid()
    )
  );

CREATE POLICY "logs_select_security"
  ON visit_logs FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid() AND profiles.role = 'security'
    )
  );

CREATE POLICY "logs_select_admin"
  ON visit_logs FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid() AND profiles.role = 'admin'
    )
  );

-- Security/guard can insert logs
CREATE POLICY "logs_insert_security"
  ON visit_logs FOR INSERT
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid() AND profiles.role IN ('security', 'admin')
    )
  );

-- Security can update (mark exit, override)
CREATE POLICY "logs_update_security"
  ON visit_logs FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid() AND profiles.role IN ('security', 'admin')
    )
  );

-- ── parking_waitlist ───────────────────────────────────────────────────────────

CREATE POLICY "waitlist_select_roles"
  ON parking_waitlist FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid() AND profiles.role IN ('security', 'admin')
    )
    OR pass_id IN (
      SELECT id FROM visitor_passes WHERE user_id = auth.uid()
    )
  );

CREATE POLICY "waitlist_insert_security"
  ON parking_waitlist FOR INSERT
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid() AND profiles.role IN ('security', 'admin')
    )
  );

CREATE POLICY "waitlist_update_security"
  ON parking_waitlist FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid() AND profiles.role IN ('security', 'admin')
    )
  );

-- ── notifications ──────────────────────────────────────────────────────────────

CREATE POLICY "notifications_select_own"
  ON notifications FOR SELECT
  USING (recipient_id = auth.uid());

CREATE POLICY "notifications_update_own"
  ON notifications FOR UPDATE
  USING (recipient_id = auth.uid());

CREATE POLICY "notifications_insert_system"
  ON notifications FOR INSERT
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid() AND profiles.role IN ('security', 'admin')
    )
    OR recipient_id = auth.uid()
  );

-- =============================================================================
-- 10. HELPER FUNCTIONS
-- =============================================================================

-- Auto-assign parking slot (FCFS) when visitor enters
CREATE OR REPLACE FUNCTION assign_parking_slot_on_entry()
RETURNS TRIGGER AS $$
DECLARE
  v_slot_id UUID;
BEGIN
  -- Only for passes with a vehicle
  IF NEW.vehicle_number IS NULL THEN
    RETURN NEW;
  END IF;

  -- Try to find an available visitor slot
  SELECT id INTO v_slot_id
  FROM parking_slots
  WHERE is_available = true
    AND slot_type = 'visitor'
  ORDER BY slot_number
  LIMIT 1;

  IF v_slot_id IS NOT NULL THEN
    -- Assign the slot
    UPDATE parking_slots
    SET is_available = false,
        current_pass_id = NEW.id
    WHERE id = v_slot_id;

    UPDATE visitor_passes
    SET assigned_slot_id = v_slot_id
    WHERE id = NEW.id;
  ELSE
    -- No slots available → add to waitlist & notify security
    INSERT INTO parking_waitlist (pass_id, society_id, position, status)
    VALUES (
      NEW.id,
      (SELECT society_id FROM profiles WHERE id = NEW.created_by),
      (SELECT COALESCE(MAX(position), 0) + 1 FROM parking_waitlist),
      'waiting'
    );

    -- Notify security
    INSERT INTO notifications (recipient_id, role, type, title, body, pass_id)
    SELECT p.id, 'security', 'parking_full',
           'Parking Full',
           'Visitor parking is full. Added to waitlist.',
           NEW.id
    FROM profiles p
    WHERE p.role = 'security' AND p.society_id = (SELECT society_id FROM profiles WHERE id = NEW.created_by);
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ─── 11. TRIGGERS ─────────────────────────────────────────────────────────────

-- Assign parking on entry
DROP TRIGGER IF EXISTS trg_assign_parking ON visit_logs;
CREATE TRIGGER trg_assign_parking
  AFTER INSERT ON visit_logs
  FOR EACH ROW EXECUTE FUNCTION assign_parking_slot_on_entry();

-- =============================================================================
-- 12. DATA RETENTION — 6-Month Archive & Auto-Delete
-- =============================================================================

-- Archive old visit_logs (move to archive table, then delete)
CREATE TABLE IF NOT EXISTS visit_logs_archive (LIKE visit_logs);

-- pg_cron job to archive logs older than 6 months
-- (Requires pg_cron extension — enable in Supabase dashboard → Database → Extensions)
SELECT cron.schedule(
  'archive-old-visit-logs',
  '0 3 * * *',  -- Every day at 3 AM
  $$
  WITH archived AS (
    INSERT INTO visit_logs_archive
    SELECT * FROM visit_logs
    WHERE exit_time IS NOT NULL AND exit_time < now() - INTERVAL '6 months'
    RETURNING id
  )
  DELETE FROM visit_logs WHERE id IN (SELECT id FROM archived);
  $$
);

-- Delete archive entries older than 12 months
SELECT cron.schedule(
  'delete-old-archive',
  '0 4 * * 0',  -- Every Sunday at 4 AM
  $$
  DELETE FROM visit_logs_archive WHERE created_at < now() - INTERVAL '12 months';
  $$
);

-- =============================================================================
-- DONE — Summary of new/changed tables:
--
-- societies              NEW     — Admin-managed society config
-- profiles                ALTERED — +full_name, phone, flat_number, tower, society_id, is_active
-- parking_slots           ALTERED — +society_id, slot_number, slot_type, current_pass_id
-- visitor_passes         ALTERED — +created_by, created_by_role, is_walk_in, visitor_phone,
--                                   vehicle_number, photo_url, qr_token, host_resident_id,
--                                   parking_valid_until, assigned_slot_id
-- visit_logs             ALTERED — +entry_method, exit_method, exit_guard_id, is_overstay,
--                                   overstay_alert_sent, overridden, overridden_by, notes
-- parking_waitlist        NEW     — FCFS queue when parking is full
-- notifications          NEW     — Per-role notification queue
-- visit_logs_archive      NEW     — 6-month retention archive
-- =============================================================================
