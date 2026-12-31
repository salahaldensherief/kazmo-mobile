-- Fix PostgreSQL 42846 in get_live_bookings_with_items:
-- bookings.start_at and bookings.end_at are `time without time zone`, not `timestamp without time zone`.
-- Combining b.date + COALESCE(b.start_time, b.start_at) avoids COALESCE(time, timestamp) type mismatch
-- and handles overnight end times cleanly.
CREATE OR REPLACE FUNCTION public.get_live_bookings_with_items(p_lounge_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_result JSONB;
BEGIN
  IF p_lounge_id IS NULL THEN
    RAISE EXCEPTION 'Invalid lounge_id parameter';
  END IF;

  IF NOT (
    public.is_super_admin()
    OR EXISTS (
      SELECT 1 FROM public.lounges l
      WHERE l.id = p_lounge_id AND l.owner_id = auth.uid()
    )
    OR public.has_lounge_permission(p_lounge_id, 'bookings.view')
    OR public.has_lounge_permission(p_lounge_id, 'sessions_control')
  ) THEN
    RAISE EXCEPTION 'Unauthorized: You do not have permission to view live bookings for this lounge' USING ERRCODE = '42501';
  END IF;

  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'id', b.id,
      'out_booking_id', b.id,
      'lounge_id', b.lounge_id,
      'user_id', b.user_id,
      'room_id', b.room_id,
      'date', b.date,
      'scheduled_start_utc', (
        CASE
          WHEN b.date IS NOT NULL AND COALESCE(b.start_time, b.start_at) IS NOT NULL
          THEN ((b.date + COALESCE(b.start_time, b.start_at)) AT TIME ZONE COALESCE(l.timezone, 'Africa/Cairo'))
          ELSE b.actual_start_time
        END
      ),
      'scheduled_end_utc', (
        CASE
          WHEN b.date IS NOT NULL AND COALESCE(b.end_time, b.end_at) IS NOT NULL THEN
            ((CASE
                WHEN COALESCE(b.start_time, b.start_at) IS NOT NULL
                 AND COALESCE(b.end_time, b.end_at) <= COALESCE(b.start_time, b.start_at)
                THEN (b.date + 1)
                ELSE b.date
              END + COALESCE(b.end_time, b.end_at)) AT TIME ZONE COALESCE(l.timezone, 'Africa/Cairo'))
          WHEN b.date IS NOT NULL AND COALESCE(b.start_time, b.start_at) IS NOT NULL AND b.duration_minutes IS NOT NULL THEN
            (((b.date + COALESCE(b.start_time, b.start_at)) + make_interval(mins => b.duration_minutes)) AT TIME ZONE COALESCE(l.timezone, 'Africa/Cairo'))
          ELSE NULL
        END
      ),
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
    )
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
  JOIN public.lounges l ON b.lounge_id = l.id;

  RETURN v_result;
END;
$function$;
