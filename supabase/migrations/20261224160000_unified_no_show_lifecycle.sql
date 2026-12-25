-- ============================================================================
-- Block 5: Unified No-Show Lifecycle
--
-- Rule:
--   - Single no-show rule and single grace period per lounge
--     (lounges.no_show_grace_minutes, default 15, range 5..120).
--   - Distinct 'no_show' value on public.booking_status enum with stored reason.
--   - Applies uniformly to cash, transfer, deposit-paid, and fully paid bookings.
--   - Deposit is recorded as kept by the lounge (deposit_forfeited = true) —
--     record only, no money movement by KAZMO.
--   - Releases the room so it can be rebooked.
--   - Schedules cron job 'process-no-show-bookings' every 5 minutes (migration
--     is committed in this PR and NOT applied to the hosted database).
--   - Legacy functions (auto_cancel_no_show_bookings, cancel_overdue_cash_bookings,
--     handle_no_show_paid_bookings) are left in place, unused.
-- ============================================================================

ALTER TYPE public.booking_status ADD VALUE IF NOT EXISTS 'no_show';

ALTER TABLE public.lounges
  ADD COLUMN IF NOT EXISTS no_show_grace_minutes integer NOT NULL DEFAULT 15;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'lounges_no_show_grace_minutes_check'
  ) THEN
    ALTER TABLE public.lounges
      ADD CONSTRAINT lounges_no_show_grace_minutes_check
      CHECK (no_show_grace_minutes BETWEEN 5 AND 120);
  END IF;
END;
$constraint$;

ALTER TABLE public.bookings
  ADD COLUMN IF NOT EXISTS no_show_reason text,
  ADD COLUMN IF NOT EXISTS no_show_recorded_at timestamp with time zone,
  ADD COLUMN IF NOT EXISTS no_show_recorded_by uuid,
  ADD COLUMN IF NOT EXISTS deposit_forfeited boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS deposit_forfeited_at timestamp with time zone,
  ADD COLUMN IF NOT EXISTS deposit_forfeited_reason text;

CREATE OR REPLACE FUNCTION public.process_no_show_bookings()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_booking record;
  v_processed integer := 0;
  v_has_prepaid boolean;
BEGIN
  FOR v_booking IN
    SELECT
      b.id,
      b.room_id,
      b.deposit_paid,
      b.deposit_amount,
      b.payment_status,
      COALESCE(l.no_show_grace_minutes, 15) AS grace_minutes
    FROM public.bookings b
    JOIN public.lounges l ON l.id = b.lounge_id
    WHERE b.checked_in_at IS NULL
      AND b.actual_start_time IS NULL
      AND (
        b.status = 'upcoming'::public.booking_status
        OR (
          b.status = 'pending'::public.booking_status
          AND (
            COALESCE(b.deposit_paid, false) IS TRUE
            OR b.payment_status IN ('paid', 'partial')
          )
        )
      )
      AND (b.date + COALESCE(b.start_time, b.start_at))
          + pg_catalog.make_interval(mins => COALESCE(l.no_show_grace_minutes, 15))
          <= (now() AT TIME ZONE COALESCE(NULLIF(pg_catalog.btrim(l.timezone), ''), 'Africa/Cairo'))
    FOR UPDATE OF b SKIP LOCKED
  LOOP
    v_has_prepaid :=
      COALESCE(v_booking.deposit_paid, false) IS TRUE
      OR v_booking.payment_status IN ('paid', 'partial');

    UPDATE public.bookings
    SET
      status = 'no_show'::public.booking_status,
      no_show_reason = 'AUTO_NO_SHOW_GRACE_EXPIRED',
      no_show_recorded_at = now(),
      cancellation_reason = COALESCE(
        cancellation_reason,
        'عدم الحضور بعد انتهاء فترة السماح'
      ),
      deposit_forfeited = CASE WHEN v_has_prepaid THEN true ELSE deposit_forfeited END,
      deposit_forfeited_at = CASE WHEN v_has_prepaid THEN now() ELSE deposit_forfeited_at END,
      deposit_forfeited_reason = CASE
        WHEN v_has_prepaid THEN 'NO_SHOW_DEPOSIT_KEPT_BY_LOUNGE'
        ELSE deposit_forfeited_reason
      END,
      updated_at = now()
    WHERE id = v_booking.id;

    -- Room release is handled by trg_sync_room_status_on_booking_end, which is
    -- extended below to include 'no_show'. No direct room write here: the real
    -- rooms.status values are available/maintenance/occupied/deleted (there is
    -- no 'reserved' state), so a 'reserved' filter would be a silent no-op.

    v_processed := v_processed + 1;
  END LOOP;

  RETURN v_processed;
END;
$function$;

REVOKE ALL ON FUNCTION public.process_no_show_bookings() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.process_no_show_bookings() TO service_role;

CREATE OR REPLACE FUNCTION public.record_booking_no_show(
  p_booking_id uuid,
  p_reason text DEFAULT 'عدم حضور العميل'
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_actor uuid := auth.uid();
  v_booking public.bookings%ROWTYPE;
  v_has_prepaid boolean;
  v_clean_reason text := COALESCE(NULLIF(pg_catalog.btrim(p_reason), ''), 'عدم حضور العميل');
BEGIN
  IF v_actor IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE = '28000';
  END IF;

  SELECT * INTO v_booking
  FROM public.bookings
  WHERE id = p_booking_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'BOOKING_NOT_FOUND' USING ERRCODE = 'P0002';
  END IF;

  IF NOT public.is_super_admin()
     AND NOT public.has_lounge_permission(v_booking.lounge_id, 'bookings.manage')
     AND NOT public.has_lounge_permission(v_booking.lounge_id, 'billing_checkout') THEN
    RAISE EXCEPTION 'NOT_AUTHORIZED' USING ERRCODE = '42501';
  END IF;

  IF v_booking.checked_in_at IS NOT NULL OR v_booking.actual_start_time IS NOT NULL THEN
    RAISE EXCEPTION 'BOOKING_ALREADY_CHECKED_IN' USING ERRCODE = '55000';
  END IF;

  IF v_booking.status NOT IN ('upcoming'::public.booking_status, 'pending'::public.booking_status) THEN
    RAISE EXCEPTION 'BOOKING_CANNOT_BE_MARKED_NO_SHOW' USING ERRCODE = '55000';
  END IF;

  v_has_prepaid :=
    COALESCE(v_booking.deposit_paid, false) IS TRUE
    OR v_booking.payment_status IN ('paid', 'partial');

  UPDATE public.bookings
  SET
    status = 'no_show'::public.booking_status,
    no_show_reason = v_clean_reason,
    no_show_recorded_at = now(),
    no_show_recorded_by = v_actor,
    cancellation_reason = COALESCE(cancellation_reason, v_clean_reason),
    deposit_forfeited = CASE WHEN v_has_prepaid THEN true ELSE deposit_forfeited END,
    deposit_forfeited_at = CASE WHEN v_has_prepaid THEN now() ELSE deposit_forfeited_at END,
    deposit_forfeited_reason = CASE
      WHEN v_has_prepaid THEN 'NO_SHOW_DEPOSIT_KEPT_BY_LOUNGE'
      ELSE deposit_forfeited_reason
    END,
    updated_at = now()
  WHERE id = p_booking_id;

  RETURN jsonb_build_object(
    'booking_id', p_booking_id,
    'status', 'no_show',
    'no_show_reason', v_clean_reason,
    'deposit_forfeited', v_has_prepaid
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.record_booking_no_show(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.record_booking_no_show(uuid, text) TO authenticated, service_role;

-- ----------------------------------------------------------------------------
-- Extend trg_sync_room_status_on_booking_end (current definition from
-- 20261207120200) to include 'no_show' so an occupied room is released when a
-- booking becomes a no-show. The real rooms.status values are
-- available/maintenance/occupied/deleted.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.trg_sync_room_status_on_booking_end()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
  IF NEW.room_id IS NOT NULL
     AND NEW.status IN (
       'cancelled'::public.booking_status,
       'rejected'::public.booking_status,
       'completed'::public.booking_status,
       'no_show'::public.booking_status
     )
     AND OLD.status IS DISTINCT FROM NEW.status THEN
    UPDATE public.rooms AS r
    SET status = 'available',
        is_available = true,
        updated_at = now()
    WHERE r.id = NEW.room_id
      AND r.status = 'occupied'
      AND r.is_active IS TRUE
      AND NOT EXISTS (
        SELECT 1
        FROM public.bookings AS b
        WHERE b.room_id = r.id
          AND b.id <> NEW.id
          AND b.status = 'in_progress'::public.booking_status
      );
  END IF;

  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS trg_sync_room_status_on_booking_end ON public.bookings;
CREATE TRIGGER trg_sync_room_status_on_booking_end
  AFTER UPDATE OF status ON public.bookings
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_sync_room_status_on_booking_end();

-- Schedule the single unified no-show job when pg_cron is installed.
-- NOTE: This migration is NOT applied to the hosted database automatically;
-- apply it deliberately to activate the scheduled cron job.
DO $cron$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'cron')
     AND EXISTS (
       SELECT 1
       FROM pg_proc p
       JOIN pg_namespace n ON n.oid = p.pronamespace
       WHERE n.nspname = 'cron' AND p.proname = 'schedule'
     ) THEN
    IF EXISTS (SELECT 1 FROM cron.job WHERE jobname = 'process-no-show-bookings') THEN
      PERFORM cron.unschedule('process-no-show-bookings');
    END IF;
    PERFORM cron.schedule(
      'process-no-show-bookings',
      '*/5 * * * *',
      $job$SELECT public.process_no_show_bookings();$job$
    );
  END IF;
END;
$cron$;
