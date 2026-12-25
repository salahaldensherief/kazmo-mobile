-- Forward-only migration: public lounge owner join requests.
-- Allows prospective lounge owners to submit a join request without an account.
-- Only super admins can read, approve, or reject requests.

BEGIN;

CREATE TABLE IF NOT EXISTS public.lounge_join_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_name text NOT NULL CHECK (char_length(trim(owner_name)) BETWEEN 2 AND 120),
  email text NOT NULL CHECK (position('@' IN trim(email)) > 1 AND char_length(trim(email)) <= 254),
  phone text NOT NULL CHECK (char_length(trim(phone)) BETWEEN 6 AND 32),
  lounge_name text NOT NULL CHECK (char_length(trim(lounge_name)) BETWEEN 2 AND 120),
  city text NOT NULL CHECK (char_length(trim(city)) BETWEEN 2 AND 80),
  address text,
  notes text,
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected')),
  rejection_reason text,
  reviewed_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  reviewed_at timestamptz,
  created_owner_id uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  created_lounge_id uuid REFERENCES public.lounges(id) ON DELETE SET NULL,
  email_status text NOT NULL DEFAULT 'pending' CHECK (email_status IN ('pending', 'sent', 'failed', 'not_configured')),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- Prevent duplicate pending requests for the same email (case-insensitive).
CREATE UNIQUE INDEX IF NOT EXISTS lounge_join_requests_pending_email_uidx
  ON public.lounge_join_requests (lower(trim(email)))
  WHERE status = 'pending';

CREATE INDEX IF NOT EXISTS lounge_join_requests_status_created_idx
  ON public.lounge_join_requests (status, created_at DESC);

ALTER TABLE public.lounge_join_requests ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS lounge_join_requests_public_insert ON public.lounge_join_requests;
CREATE POLICY lounge_join_requests_public_insert
  ON public.lounge_join_requests
  FOR INSERT
  TO anon, authenticated
  WITH CHECK (
    status = 'pending'
    AND rejection_reason IS NULL
    AND reviewed_by IS NULL
    AND reviewed_at IS NULL
    AND created_owner_id IS NULL
    AND created_lounge_id IS NULL
    AND email_status = 'pending'
  );

DROP POLICY IF EXISTS lounge_join_requests_super_admin_select ON public.lounge_join_requests;
CREATE POLICY lounge_join_requests_super_admin_select
  ON public.lounge_join_requests
  FOR SELECT
  TO authenticated
  USING (public.is_super_admin());

DROP POLICY IF EXISTS lounge_join_requests_super_admin_update ON public.lounge_join_requests;
CREATE POLICY lounge_join_requests_super_admin_update
  ON public.lounge_join_requests
  FOR UPDATE
  TO authenticated
  USING (public.is_super_admin())
  WITH CHECK (public.is_super_admin());

DROP POLICY IF EXISTS lounge_join_requests_super_admin_delete ON public.lounge_join_requests;
CREATE POLICY lounge_join_requests_super_admin_delete
  ON public.lounge_join_requests
  FOR DELETE
  TO authenticated
  USING (public.is_super_admin());

REVOKE ALL ON TABLE public.lounge_join_requests FROM PUBLIC;
GRANT INSERT ON TABLE public.lounge_join_requests TO anon, authenticated;
GRANT SELECT, UPDATE, DELETE ON TABLE public.lounge_join_requests TO authenticated;

CREATE OR REPLACE FUNCTION public.touch_lounge_join_requests_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_touch_lounge_join_requests_updated_at ON public.lounge_join_requests;
CREATE TRIGGER trg_touch_lounge_join_requests_updated_at
  BEFORE UPDATE ON public.lounge_join_requests
  FOR EACH ROW
  EXECUTE FUNCTION public.touch_lounge_join_requests_updated_at();

COMMIT;
