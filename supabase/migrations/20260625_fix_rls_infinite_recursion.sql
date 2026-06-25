-- =============================================================================
-- GatePass — FIX: "infinite recursion detected in policy for relation 'profiles'"
-- =============================================================================
-- ROOT CAUSE
--   Every RLS policy that checks the current user's role does:
--     EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
--   A policy ON `profiles` that *queries* `profiles` triggers Postgres' infinite
--   recursion guard → ALL queries against ALL RLS tables fail after login,
--   because nearly every table's policy references profiles.
--
-- FIX (Supabase-recommended pattern)
--   Create a SECURITY DEFINER function that reads the role BYPASSING RLS, then
--   rewrite every policy to call that function instead of querying profiles.
--   Idempotent — safe to re-run.
-- =============================================================================

-- ─── STEP 1. Helper functions (bypass RLS, search_path-locked) ──────────────

-- Returns the current user's role, or NULL if not authenticated / no profile.
CREATE OR REPLACE FUNCTION public.current_user_role()
RETURNS TEXT
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = public
AS $$
  SELECT role FROM public.profiles WHERE id = auth.uid();
$$;

-- Returns TRUE if the current user's role is in the supplied list.
CREATE OR REPLACE FUNCTION public.current_user_is_role(p_roles TEXT[])
RETURNS BOOLEAN
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid() AND role = ANY(p_roles)
  );
$$;

-- Grant execute to authenticated users (RLS-bypass read of own role only).
REVOKE ALL ON FUNCTION public.current_user_role() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.current_user_is_role(TEXT[]) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.current_user_role() TO authenticated;
GRANT EXECUTE ON FUNCTION public.current_user_is_role(TEXT[]) TO authenticated;

-- ─── STEP 2. SOCIETIES ──────────────────────────────────────────────────────
DROP POLICY IF EXISTS "admins_full_access_societies" ON societies;
CREATE POLICY "admins_full_access_societies" ON societies FOR ALL
  USING (public.current_user_role() = 'admin');

-- ─── STEP 3. PROFILES (the table that was recursing) ────────────────────────
DROP POLICY IF EXISTS "profiles_select_own"        ON public.profiles;
DROP POLICY IF EXISTS "profiles_update_own"        ON public.profiles;
DROP POLICY IF EXISTS "admins_select_profiles"     ON public.profiles;
DROP POLICY IF EXISTS "profiles_insert_own"        ON public.profiles;

-- A user can always see / edit their own row.
CREATE POLICY "profiles_select_own" ON public.profiles FOR SELECT
  USING (id = auth.uid());
CREATE POLICY "profiles_insert_own" ON public.profiles FOR INSERT
  WITH CHECK (id = auth.uid());
CREATE POLICY "profiles_update_own" ON public.profiles FOR UPDATE
  USING (id = auth.uid());

-- Admins can read every profile (uses the RLS-bypass helper — NO recursion).
CREATE POLICY "admins_select_profiles" ON public.profiles FOR SELECT
  USING (public.current_user_role() = 'admin');

-- ─── STEP 4. PARKING SLOTS ──────────────────────────────────────────────────
DROP POLICY IF EXISTS "slots_select_all_roles"      ON parking_slots;
DROP POLICY IF EXISTS "slots_update_admin_only"     ON parking_slots;
DROP POLICY IF EXISTS "slots_update_admin_or_security" ON parking_slots;

CREATE POLICY "slots_select_all_roles" ON parking_slots FOR SELECT
  USING (auth.uid() IS NOT NULL);

CREATE POLICY "slots_update_admin_or_security" ON parking_slots FOR UPDATE
  USING (public.current_user_is_role(ARRAY['admin', 'security']));

-- ─── STEP 5. VISITOR PASSES ─────────────────────────────────────────────────
DROP POLICY IF EXISTS "passes_select_own"                ON visitor_passes;
DROP POLICY IF EXISTS "passes_select_security"           ON visitor_passes;
DROP POLICY IF EXISTS "passes_select_admin"              ON visitor_passes;
DROP POLICY IF EXISTS "passes_insert_resident"           ON visitor_passes;
DROP POLICY IF EXISTS "passes_insert_security"           ON visitor_passes;
DROP POLICY IF EXISTS "passes_update_owner_or_security"  ON visitor_passes;

CREATE POLICY "passes_select_own" ON visitor_passes FOR SELECT
  USING (host_resident_id = auth.uid() OR user_id = auth.uid());

CREATE POLICY "passes_select_security" ON visitor_passes FOR SELECT
  USING (public.current_user_role() = 'security');

CREATE POLICY "passes_select_admin" ON visitor_passes FOR SELECT
  USING (public.current_user_role() = 'admin');

CREATE POLICY "passes_insert_resident" ON visitor_passes FOR INSERT
  WITH CHECK (created_by = auth.uid() AND created_by_role = 'resident');

CREATE POLICY "passes_insert_security" ON visitor_passes FOR INSERT
  WITH CHECK (created_by = auth.uid() AND created_by_role = 'security');

CREATE POLICY "passes_update_owner_or_security" ON visitor_passes FOR UPDATE
  USING (
    user_id = auth.uid()
    OR host_resident_id = auth.uid()
    OR public.current_user_is_role(ARRAY['security', 'admin'])
  );

-- ─── STEP 6. VISIT LOGS ─────────────────────────────────────────────────────
DROP POLICY IF EXISTS "logs_select_resident"  ON visit_logs;
DROP POLICY IF EXISTS "logs_select_security"  ON visit_logs;
DROP POLICY IF EXISTS "logs_select_admin"     ON visit_logs;
DROP POLICY IF EXISTS "logs_insert_security"  ON visit_logs;
DROP POLICY IF EXISTS "logs_update_security"  ON visit_logs;

CREATE POLICY "logs_select_resident" ON visit_logs FOR SELECT
  USING (
    pass_id IN (
      SELECT id FROM visitor_passes
      WHERE host_resident_id = auth.uid() OR user_id = auth.uid()
    )
  );

CREATE POLICY "logs_select_security" ON visit_logs FOR SELECT
  USING (public.current_user_role() = 'security');

CREATE POLICY "logs_select_admin" ON visit_logs FOR SELECT
  USING (public.current_user_role() = 'admin');

CREATE POLICY "logs_insert_security" ON visit_logs FOR INSERT
  WITH CHECK (public.current_user_is_role(ARRAY['security', 'admin']));

CREATE POLICY "logs_update_security" ON visit_logs FOR UPDATE
  USING (public.current_user_is_role(ARRAY['security', 'admin']));

-- ─── STEP 7. PARKING WAITLIST ───────────────────────────────────────────────
DROP POLICY IF EXISTS "waitlist_select_roles"      ON parking_waitlist;
DROP POLICY IF EXISTS "waitlist_insert_security"   ON parking_waitlist;
DROP POLICY IF EXISTS "waitlist_update_security"   ON parking_waitlist;

CREATE POLICY "waitlist_select_roles" ON parking_waitlist FOR SELECT
  USING (
    public.current_user_is_role(ARRAY['security', 'admin'])
    OR pass_id IN (SELECT id FROM visitor_passes WHERE user_id = auth.uid())
  );

CREATE POLICY "waitlist_insert_security" ON parking_waitlist FOR INSERT
  WITH CHECK (public.current_user_is_role(ARRAY['security', 'admin']));

CREATE POLICY "waitlist_update_security" ON parking_waitlist FOR UPDATE
  USING (public.current_user_is_role(ARRAY['security', 'admin']));

-- ─── STEP 8. NOTIFICATIONS ──────────────────────────────────────────────────
DROP POLICY IF EXISTS "notifications_select_own"   ON notifications;
DROP POLICY IF EXISTS "notifications_update_own"   ON notifications;
DROP POLICY IF EXISTS "notifications_insert_system" ON notifications;

CREATE POLICY "notifications_select_own" ON notifications FOR SELECT
  USING (recipient_id = auth.uid());

CREATE POLICY "notifications_update_own" ON notifications FOR UPDATE
  USING (recipient_id = auth.uid());

CREATE POLICY "notifications_insert_system" ON notifications FOR INSERT
  WITH CHECK (
    recipient_id = auth.uid()
    OR public.current_user_is_role(ARRAY['security', 'admin'])
  );

-- =============================================================================
-- DONE. After running this, re-test login in the app — the
-- "infinite recursion detected in policy" error will be gone.
-- =============================================================================
