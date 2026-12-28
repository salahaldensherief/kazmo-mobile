CREATE OR REPLACE FUNCTION public.get_all_bookings_admin(p_lounge_id uuid DEFAULT NULL::uuid, p_status text DEFAULT NULL::text, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0, p_search text DEFAULT NULL::text, p_payment_status text DEFAULT NULL::text, p_date date DEFAULT NULL::date)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'pg_temp'
AS $function$
DECLARE
  v_super boolean;
  v_lounge_ids uuid[];
  v_target_lounge uuid;
  v_result JSONB;
BEGIN
  PERFORM private.require_active_booking_actor();
  IF p_limit IS NULL OR p_limit NOT BETWEEN 1 AND 1000 OR p_offset IS NULL OR p_offset < 0 THEN
    RAISE EXCEPTION 'INVALID_BOOKING_PAGE' USING ERRCODE='22023';
  END IF;
  v_super := public.is_super_admin();
  IF p_lounge_id IS NOT NULL AND v_super IS NOT TRUE
    AND public.has_lounge_permission(p_lounge_id, 'bookings.view') IS NOT TRUE THEN
    RAISE EXCEPTION 'BOOKING_READ_PERMISSION_DENIED' USING ERRCODE='42501';
  END IF;
  v_target_lounge := p_lounge_id;
  IF v_super IS NOT TRUE THEN
    SELECT COALESCE(array_agg(l.id), '{}'::uuid[]) INTO v_lounge_ids
    FROM public.lounges l WHERE public.has_lounge_permission(l.id, 'bookings.view') IS TRUE;
  END IF;

  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'id', b.id,
      'out_booking_id', b.id,
      'user_id', b.user_id,
      'lounge_id', b.lounge_id,
      'room_id', b.room_id,
      'user_name', COALESCE(b.user_name, p.full_name, 'Walk-in Customer'),
      'customer_name', COALESCE(b.user_name, p.full_name, 'Walk-in Customer'),
      'user_phone', COALESCE(b.user_phone, p.phone),
      'customer_phone', COALESCE(b.user_phone, p.phone),
      'user_email', p.email,
      'customer_email', p.email,
      'room_name', COALESCE(r.name_ar, r.name_en, r.name, 'Room'),
      'out_room_name', COALESCE(r.name_ar, r.name_en, r.name, 'Room'),
      'controllers_count', r.controllers_count,
      'screen_size', r.screen_size,
      'out_booking_date', b.date,
      'date', b.date,
      'scheduled_start_utc', CASE
        WHEN b.date IS NOT NULL AND COALESCE(b.start_time, b.start_at) IS NOT NULL
        THEN ((b.date + COALESCE(b.start_time, b.start_at)) AT TIME ZONE COALESCE(l.timezone, 'Africa/Cairo'))
        ELSE NULL
      END,
      'scheduled_end_utc', CASE
        WHEN b.date IS NOT NULL AND COALESCE(b.end_time, b.end_at) IS NOT NULL
        THEN (
          CASE
            WHEN COALESCE(b.start_time, b.start_at) IS NOT NULL
                 AND COALESCE(b.end_time, b.end_at) < COALESCE(b.start_time, b.start_at)
            THEN ((b.date + 1) + COALESCE(b.end_time, b.end_at))
            ELSE (b.date + COALESCE(b.end_time, b.end_at))
          END
          AT TIME ZONE COALESCE(l.timezone, 'Africa/Cairo')
        )
        ELSE NULL
      END,
      'out_start_time', COALESCE(b.start_time, b.start_at),
      'start_time', COALESCE(b.start_time, b.start_at),
      'out_end_time', COALESCE(b.end_time, b.end_at),
      'end_time', COALESCE(b.end_time, b.end_at),
      'duration_minutes', b.duration_minutes,
      'status', b.status,
      'out_booking_status', b.status,
      'confirmation_status', b.confirmation_status,
      'payment_status', b.payment_status,
      'out_payment_status', b.payment_status,
      'payment_method', b.payment_method,
      'out_payment_method', b.payment_method
    ) || jsonb_build_object(
      'total_price', b.total_price,
      'out_total_price', b.total_price,
      'addons_price', b.addons_price,
      'out_addons_price', b.addons_price,
      'credit_applied', COALESCE(b.credit_applied, 0),
      'deposit_required', COALESCE(b.deposit_required, false),
      'deposit_amount', COALESCE(b.deposit_amount, 0),
      'deposit_paid', COALESCE(b.deposit_paid, false),
      'deposit_forfeited', COALESCE(b.deposit_forfeited, false),
      'deposit_forfeited_reason', b.deposit_forfeited_reason,
      'no_show_reason', b.no_show_reason,
      'transaction_reference', b.transaction_reference,
      'voucher_code', b.applied_voucher_code,
      'discount_amount', b.discount_amount,
      'discount_percentage', b.discount_percentage,
      'discount_reason', b.discount_reason,
      'play_mode', b.play_mode,
      'room_price', b.room_price,
      'shift_id', b.shift_id,
      'created_at', b.created_at,
      'checked_in_at', b.checked_in_at,
      'cancellation_reason', b.cancellation_reason,
      'cancelled_by', b.cancelled_by,
      'cancelled_at', b.cancelled_at,
      'rejection_reason', NULL::text,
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
      ),
      'extras', (
        SELECT COALESCE(jsonb_agg(
          jsonb_build_object(
            'id', bi.id,
            'extra_id', bi.extra_id,
            'name', bi.name,
            'quantity', bi.quantity,
            'unit_price', bi.unit_price,
            'total_price', bi.total_price,
            'status', bi.status
          )
        ), '[]'::jsonb)
        FROM public.booking_items bi
        WHERE bi.booking_id = b.id
      )
    )
  ), '[]'::jsonb) INTO v_result
  FROM (
    SELECT bk.*
    FROM public.bookings bk
    LEFT JOIN public.profiles pr ON bk.user_id = pr.id
    LEFT JOIN public.rooms rm ON bk.room_id = rm.id
    WHERE (v_target_lounge IS NULL OR bk.lounge_id = v_target_lounge)
      AND (v_super IS TRUE OR bk.lounge_id = ANY(v_lounge_ids))
      AND (p_status IS NULL OR p_status = '' OR bk.status::text = p_status)
      AND (p_payment_status IS NULL OR p_payment_status = '' OR bk.payment_status = p_payment_status)
      AND (p_date IS NULL OR bk.date = p_date)
      AND (
        p_search IS NULL
        OR p_search = ''
        OR bk.id::text ILIKE '%' || p_search || '%'
        OR bk.user_name ILIKE '%' || p_search || '%'
        OR bk.user_phone ILIKE '%' || p_search || '%'
        OR pr.full_name ILIKE '%' || p_search || '%'
        OR pr.phone ILIKE '%' || p_search || '%'
        OR pr.email ILIKE '%' || p_search || '%'
        OR rm.name ILIKE '%' || p_search || '%'
      )
    ORDER BY bk.created_at DESC, bk.id
    LIMIT p_limit
    OFFSET p_offset
  ) b
  LEFT JOIN public.profiles p ON b.user_id = p.id
  LEFT JOIN public.rooms r ON b.room_id = r.id
  JOIN public.lounges l ON b.lounge_id = l.id;

  RETURN v_result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_lounge_bookings_page(p_lounge_id uuid, p_page integer DEFAULT 1, p_page_size integer DEFAULT 20)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_page integer := GREATEST(COALESCE(p_page, 1), 1);
  v_page_size integer := LEAST(GREATEST(COALESCE(p_page_size, 20), 1), 100);
  v_offset integer;
  v_total_count integer;
  v_result jsonb;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;

  IF p_lounge_id IS NULL THEN
    RAISE EXCEPTION 'p_lounge_id cannot be NULL' USING ERRCODE = '22023';
  END IF;

  PERFORM private.assert_lounge_operator(p_lounge_id, true);

  v_offset := (v_page - 1) * v_page_size;

  SELECT count(*)
  INTO v_total_count
  FROM public.bookings
  WHERE lounge_id = p_lounge_id;

  SELECT COALESCE(
    jsonb_agg(
      jsonb_build_object(
        'total_count', v_total_count,
        'page', v_page,
        'page_size', v_page_size,
        'data', jsonb_build_object(
          'id', b.id,
          'out_booking_id', b.id,
          'user_id', b.user_id,
          'lounge_id', b.lounge_id,
          'room_id', b.room_id,
          'user_name', COALESCE(b.user_name, p.full_name, 'Walk-in Customer'),
          'user_phone', COALESCE(b.user_phone, p.phone),
          'user_email', p.email,
          'room_name', COALESCE(r.name_ar, r.name_en, r.name, 'Room'),
          'out_room_name', COALESCE(r.name_ar, r.name_en, r.name, 'Room'),
          'controllers_count', r.controllers_count,
          'screen_size', r.screen_size,
          'out_booking_date', b.date,
          'date', b.date,
          'out_start_time', COALESCE(b.start_time, b.start_at),
          'start_time', COALESCE(b.start_time, b.start_at),
          'out_end_time', COALESCE(b.end_time, b.end_at),
          'end_time', COALESCE(b.end_time, b.end_at),
          'duration_minutes', b.duration_minutes,
          'status', b.status,
          'out_booking_status', b.status,
          'confirmation_status', b.confirmation_status,
          'payment_status', b.payment_status,
          'out_payment_status', b.payment_status,
          'payment_method', b.payment_method,
          'out_payment_method', b.payment_method,
          'total_price', b.total_price,
          'out_total_price', b.total_price,
          'addons_price', b.addons_price,
          'out_addons_price', b.addons_price,
          'credit_applied', COALESCE(b.credit_applied, 0),
          'deposit_required', COALESCE(b.deposit_required, false),
          'deposit_amount', COALESCE(b.deposit_amount, 0),
          'deposit_paid', COALESCE(b.deposit_paid, false),
          'deposit_forfeited', COALESCE(b.deposit_forfeited, false),
          'transaction_reference', b.transaction_reference,
          'voucher_discount', COALESCE(b.discount_amount, 0),
          'voucher_code', b.applied_voucher_code,
          'discount_amount', b.discount_amount,
          'discount_percentage', b.discount_percentage,
          'discount_reason', b.discount_reason,
          'play_mode', b.play_mode,
          'room_price', b.room_price,
          'shift_id', b.shift_id,
          'created_at', b.created_at,
          'checked_in_at', b.checked_in_at,
          'out_visit_number', b.visit_num,
          'visit_number', b.visit_num,
          'canteen_orders', (
            SELECT COALESCE(
              jsonb_agg(
                jsonb_build_object(
                  'id', co.id,
                  'items', co.items,
                  'total_price', co.total_price,
                  'status', co.status,
                  'created_at', co.created_at
                )
              ),
              '[]'::jsonb
            )
            FROM public.canteen_orders AS co
            WHERE co.booking_id = b.id
          ),
          'extras', (
            SELECT COALESCE(
              jsonb_agg(
                jsonb_build_object(
                  'id', bi.id,
                  'extra_id', bi.extra_id,
                  'name', bi.name,
                  'quantity', bi.quantity,
                  'unit_price', bi.unit_price,
                  'total_price', bi.total_price,
                  'status', bi.status
                )
              ),
              '[]'::jsonb
            )
            FROM public.booking_items AS bi
            WHERE bi.booking_id = b.id
          )
        )
      )
    ),
    '[]'::jsonb
  )
  INTO v_result
  FROM (
    SELECT
      bk.*,
      DENSE_RANK() OVER (
        PARTITION BY
          CASE
            WHEN bk.user_id IS NOT NULL AND btrim(bk.user_id::text) <> ''
              THEN bk.user_id::text
            WHEN bk.user_phone IS NOT NULL
              AND btrim(bk.user_phone) <> ''
              AND bk.user_phone <> 'null'
              AND bk.user_phone <> 'No Phone'
              THEN btrim(bk.user_phone)
            ELSE bk.id::text
          END
        ORDER BY bk.created_at ASC
      ) AS visit_num
    FROM public.bookings AS bk
    WHERE bk.lounge_id = p_lounge_id
    ORDER BY bk.created_at DESC
    LIMIT v_page_size
    OFFSET v_offset
  ) AS b
  LEFT JOIN public.profiles AS p ON b.user_id = p.id
  LEFT JOIN public.rooms AS r ON b.room_id = r.id;

  RETURN v_result;
END;
$function$;
