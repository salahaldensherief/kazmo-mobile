-- Forward repair after 20261229114607. Keep wall-clock inputs separate
-- from instants and source collected amounts only from the ledger projection.
DO $guard$
BEGIN
  IF to_regprocedure('private.booking_financial_amounts(uuid)') IS NULL
     OR to_regprocedure('private.require_active_booking_actor()') IS NULL
     OR to_regprocedure('private.can_operate_playspot_lounge(uuid)') IS NULL
     OR to_regprocedure('public.get_live_bookings_with_items(uuid)') IS NULL THEN
    RAISE EXCEPTION 'Missing live booking prerequisites';
  END IF;
  -- Validate dependent fields before replacing the RPC, even on empty tables.
  PERFORM b.credit_applied, b.deposit_required, b.deposit_paid, b.deposit_amount,
          b.confirmation_status, b.selected_activity_id, b.pricing_snapshot,
          b.open_time_started_at, b.open_time_closed_at, b.open_time_pricing_snapshot,
          b.cashier_booking_timezone, b.checked_in_at, b.actual_start_time,
          b.date + COALESCE(b.start_time, b.start_at),
          b.date + COALESCE(b.end_time, b.end_at)
    FROM public.bookings b WHERE false;
END;
$guard$;

CREATE OR REPLACE FUNCTION public.get_live_bookings_with_items(p_lounge_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_result JSONB;
BEGIN
  -- live_bookings_active_actor_guard_v1
  PERFORM private.require_active_booking_actor();
  -- Retained JWTs must not outlive an Auth ban or soft deletion.
  IF EXISTS (
    SELECT 1 FROM auth.users u WHERE u.id = auth.uid()
      AND (u.banned_until > now() OR u.deleted_at IS NOT NULL)
  ) THEN
    RAISE EXCEPTION 'Active Auth account required' USING ERRCODE = '42501';
  END IF;

  IF p_lounge_id IS NULL THEN
    RAISE EXCEPTION 'Invalid lounge_id parameter';
  END IF;

  IF (
    private.can_operate_playspot_lounge(p_lounge_id) IS TRUE
    AND (
      public.is_super_admin() IS TRUE
      OR EXISTS (
        SELECT 1 FROM public.lounges l
        WHERE l.id = p_lounge_id AND l.owner_id = auth.uid()
      )
      OR public.has_lounge_permission(p_lounge_id, 'bookings.view') IS TRUE
      OR public.has_lounge_permission(p_lounge_id, 'sessions_control') IS TRUE
    )
  ) IS NOT TRUE THEN
    RAISE EXCEPTION 'Unauthorized: You do not have permission to view live bookings for this lounge' USING ERRCODE = '42501';
  END IF;

  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'deposit_required', b.deposit_required,
      'deposit_paid', b.deposit_paid,
      'deposit_amount', b.deposit_amount,
      'confirmation_status', b.confirmation_status,
      'selected_activity_id', b.selected_activity_id,
      'pricing_snapshot', b.pricing_snapshot,
      'server_now_utc', statement_timestamp(),
      'credit_applied', b.credit_applied
    ) || jsonb_build_object(
      'id', b.id,
      'out_booking_id', b.id,
      'lounge_id', b.lounge_id,
      'user_id', b.user_id,
      'room_id', b.room_id,
      'date', b.date,
      'scheduled_start_utc', COALESCE(
        (b.date + timing.starts) AT TIME ZONE timing.zone_name,
        b.actual_start_time
      ),
      'scheduled_end_utc', (
        CASE
          WHEN timing.ends IS NOT NULL THEN
            b.date + timing.ends + CASE WHEN timing.ends <= timing.starts
              THEN interval '1 day' ELSE interval '0 days' END
          WHEN b.duration_minutes IS NOT NULL THEN
            b.date + timing.starts + make_interval(mins => b.duration_minutes)
        END
      ) AT TIME ZONE timing.zone_name,
      'payment_status', b.payment_status,
      'payment_method', b.payment_method,
      'is_open_time', b.is_open_time,
      'start_time', b.start_time,
      'end_time', b.end_time,
      'duration_minutes', b.duration_minutes,
      'total_price', b.total_price,
      'addons_price', b.addons_price,
      'status', b.status,
      'created_at', b.created_at,
      'checked_in_at', b.checked_in_at,
      'open_time_started_at', b.open_time_started_at,
      'open_time_closed_at', b.open_time_closed_at,
      'open_time_pricing_snapshot', b.open_time_pricing_snapshot,
      'user_name', COALESCE(b.user_name, p.full_name, 'Walk-in Customer'),
      'user_phone', COALESCE(b.user_phone, p.phone),
      'room_name', COALESCE(r.name_ar, r.name_en, r.name, 'Room'),
      'visit_number', b.visit_num,
      'out_visit_number', b.visit_num,
      'canteen_orders', (
        SELECT COALESCE(jsonb_agg(
          jsonb_build_object(
            'id', co.id,
            'items', co.items,
            'total_price', co.total_price,
            'note', co.note,
            'status', co.status,
            'created_at', co.created_at
          )
        ), '[]'::jsonb)
        FROM public.canteen_orders co
        WHERE co.booking_id = b.id
      )
    ) || private.booking_financial_amounts(b.id)
  ), '[]'::jsonb) INTO v_result
  FROM (
    SELECT
      bk.*,
      (
        SELECT 1 + count(DISTINCT previous.created_at)
        FROM public.bookings AS previous
        WHERE previous.lounge_id = bk.lounge_id
          AND previous.created_at < bk.created_at
          AND previous.status IN ('in_progress'::public.booking_status, 'completed'::public.booking_status)
          AND (
            (bk.user_id IS NOT NULL AND previous.user_id = bk.user_id)
            OR (
              bk.user_id IS NULL
              AND previous.user_id IS NULL
              AND NULLIF(btrim(bk.user_phone), '') IS NOT NULL
              AND bk.user_phone NOT IN ('null', 'No Phone')
              AND btrim(previous.user_phone) = btrim(bk.user_phone)
            )
          )
      ) AS visit_num
    FROM public.bookings bk
    WHERE bk.lounge_id = p_lounge_id AND bk.status = 'in_progress'::public.booking_status
    ORDER BY bk.created_at DESC
  ) b
  LEFT JOIN public.profiles p ON b.user_id = p.id
  LEFT JOIN public.rooms r ON b.room_id = r.id
  JOIN public.lounges l ON b.lounge_id = l.id
  CROSS JOIN LATERAL (
    SELECT COALESCE(b.start_time, b.start_at) AS starts,
           COALESCE(b.end_time, b.end_at) AS ends,
           COALESCE(NULLIF(b.cashier_booking_timezone, ''), NULLIF(l.timezone, ''), 'Africa/Cairo') AS zone_name
  ) timing;

  RETURN v_result;
END;
$function$;

REVOKE EXECUTE ON FUNCTION public.get_live_bookings_with_items(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_live_bookings_with_items(uuid) TO authenticated;
