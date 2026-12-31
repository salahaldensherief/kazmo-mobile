-- Forward-only canteen order & live-request lifecycle hardening.
-- 1. Pending/upcoming future bookings keep their room-scoped canteen orders
--    attached to the booking, but must NOT fire premature live preparation alerts
--    until the session is actually in_progress (or it is a direct counter sale).
-- 2. Terminal non-completed bookings (cancelled, rejected, expired, no_show)
--    atomically cancel unfulfilled canteen orders, booking items, service calls,
--    and client requests, restoring tracked stock EXACTLY ONCE.
-- 3. Live request reads resolve authoritative customer & room identity from
--    bookings + profiles + rooms so cashiers never see "Anonymous" when authorized.

DO $guard$
BEGIN
  IF to_regclass('public.bookings') IS NULL
     OR to_regclass('public.canteen_orders') IS NULL
     OR to_regclass('public.canteen_order_items') IS NULL
     OR to_regclass('public.booking_items') IS NULL
     OR to_regclass('public.extras') IS NULL
     OR to_regclass('public.service_calls') IS NULL
     OR to_regclass('public.client_requests') IS NULL THEN
    RAISE EXCEPTION 'Missing canteen lifecycle prerequisite tables';
  END IF;
END;
$guard$;

-- Atomically cancel unfulfilled canteen orders and related live requests for a
-- booking that entered a terminal non-completed status, and restock tracked
-- extras exactly once (only for orders actually transitioned to 'cancelled').
CREATE OR REPLACE FUNCTION private.cancel_unfulfilled_booking_canteen_orders(p_booking_id uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_cancelled_count integer := 0;
BEGIN
  IF p_booking_id IS NULL THEN
    RETURN 0;
  END IF;

  WITH cancelled_orders AS (
    UPDATE public.canteen_orders AS co
    SET status = 'cancelled',
        is_attended = true,
        is_read = true,
        updated_at = now()
    WHERE co.booking_id = p_booking_id
      AND COALESCE(co.status, 'pending') NOT IN ('completed', 'delivered', 'resolved', 'cancelled')
      AND COALESCE(co.is_attended, false) IS NOT TRUE
    RETURNING co.id, co.items
  ),
  item_demands AS (
    -- Modern normalized order items: restore standalone items and combo components,
    -- never combo_parent (components carry the tracked stock).
    SELECT coi.extra_id, coi.quantity::bigint AS qty
    FROM public.canteen_order_items AS coi
    JOIN cancelled_orders AS co ON co.id = coi.order_id
    WHERE coi.extra_id IS NOT NULL
      AND COALESCE(coi.line_kind, 'item') <> 'combo_parent'
      AND coi.quantity > 0
    UNION ALL
    -- Legacy fallback for orders without canteen_order_items rows.
    SELECT
      NULLIF(COALESCE(elem->>'extra_id', elem->>'product_id'), '')::uuid AS extra_id,
      COALESCE((elem->>'quantity')::bigint, 0) AS qty
    FROM cancelled_orders AS co
    CROSS JOIN LATERAL jsonb_array_elements(
      CASE WHEN jsonb_typeof(co.items) = 'array' THEN co.items ELSE '[]'::jsonb END
    ) AS elem
    WHERE NOT EXISTS (
      SELECT 1 FROM public.canteen_order_items AS coi WHERE coi.order_id = co.id
    )
      AND COALESCE((elem->>'is_combo')::boolean, false) IS NOT TRUE
      AND NULLIF(COALESCE(elem->>'extra_id', elem->>'product_id'), '') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
      AND COALESCE((elem->>'quantity')::bigint, 0) > 0
  ),
  aggregated_demands AS (
    SELECT extra_id, SUM(qty)::integer AS restore_qty
    FROM item_demands
    WHERE extra_id IS NOT NULL AND qty > 0
    GROUP BY extra_id
  ),
  locked_extras AS (
    SELECT e.id
    FROM public.extras AS e
    JOIN aggregated_demands AS ad ON ad.extra_id = e.id
    WHERE e.track_stock IS TRUE
    ORDER BY e.id
    FOR UPDATE
  ),
  restocked AS (
    UPDATE public.extras AS e
    SET stock_quantity = COALESCE(e.stock_quantity, 0) + ad.restore_qty
    FROM aggregated_demands AS ad
    JOIN locked_extras AS le ON le.id = ad.extra_id
    WHERE e.id = ad.extra_id
    RETURNING e.id
  )
  SELECT (SELECT count(*)::integer FROM cancelled_orders)
  INTO v_cancelled_count;

  -- Keep mirrored booking_items, service_calls, and client_requests clean so
  -- no rejected/cancelled/expired/no_show booking leaves actionable orphans.
  UPDATE public.booking_items AS bi
  SET status = 'cancelled',
      is_attended = true,
      is_read = true
  WHERE bi.booking_id = p_booking_id
    AND COALESCE(bi.status, 'pending') NOT IN ('completed', 'delivered', 'resolved', 'cancelled')
    AND COALESCE(bi.is_attended, false) IS NOT TRUE;

  UPDATE public.service_calls AS sc
  SET status = 'cancelled',
      is_attended = true,
      is_read = true,
      updated_at = now()
  WHERE sc.booking_id = p_booking_id
    AND COALESCE(sc.status, 'pending') NOT IN ('completed', 'resolved', 'cancelled')
    AND COALESCE(sc.is_attended, false) IS NOT TRUE;

  UPDATE public.client_requests AS cr
  SET status = 'cancelled',
      is_attended = true,
      is_read = true
  WHERE cr.booking_id = p_booking_id
    AND COALESCE(cr.status, 'pending') NOT IN ('completed', 'resolved', 'cancelled')
    AND COALESCE(cr.is_attended, false) IS NOT TRUE;

  RETURN v_cancelled_count;
END;
$function$;

REVOKE ALL ON FUNCTION private.cancel_unfulfilled_booking_canteen_orders(uuid) FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION private.trg_cleanup_canteen_on_booking_terminal()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
  IF NEW.status IN (
    'cancelled'::public.booking_status,
    'rejected'::public.booking_status,
    'expired'::public.booking_status,
    'no_show'::public.booking_status
  ) AND OLD.status IS DISTINCT FROM NEW.status THEN
    PERFORM private.cancel_unfulfilled_booking_canteen_orders(NEW.id);
  END IF;
  RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION private.trg_cleanup_canteen_on_booking_terminal() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_cleanup_canteen_on_booking_terminal ON public.bookings;
CREATE TRIGGER trg_cleanup_canteen_on_booking_terminal
  AFTER UPDATE OF status ON public.bookings
  FOR EACH ROW
  WHEN (
    NEW.status IN (
      'cancelled'::public.booking_status,
      'rejected'::public.booking_status,
      'expired'::public.booking_status,
      'no_show'::public.booking_status
    )
    AND OLD.status IS DISTINCT FROM NEW.status
  )
  EXECUTE FUNCTION private.trg_cleanup_canteen_on_booking_terminal();

-- Keep active_lounge_requests aligned: future pending/upcoming booking canteen
-- orders stay attached to their booking and become live prep requests only once
-- the booking is in_progress (or for direct counter sales without booking_id).
CREATE OR REPLACE VIEW public.active_lounge_requests WITH (security_invoker = true) AS
 SELECT co.id AS request_id,
    co.lounge_id,
    co.booking_id,
    co.user_id,
    'canteen_order'::text AS request_type,
    co.status,
    co.is_attended,
    co.is_read,
    co.created_at,
    to_jsonb(co.*) AS request_data
   FROM public.canteen_orders co
     LEFT JOIN public.bookings b ON b.id = co.booking_id
  WHERE (co.status = ANY (ARRAY['pending'::text, 'in_progress'::text]))
    AND co.is_attended IS FALSE
    AND (co.booking_id IS NULL OR b.status = 'in_progress'::public.booking_status)
UNION ALL
 SELECT sc.id AS request_id,
    sc.lounge_id,
    sc.booking_id,
    sc.user_id,
    'service_call'::text AS request_type,
    sc.status,
    sc.is_attended,
    sc.is_read,
    sc.created_at,
    to_jsonb(sc.*) AS request_data
   FROM public.service_calls sc
     LEFT JOIN public.bookings b ON b.id = sc.booking_id
  WHERE (sc.status = ANY (ARRAY['pending'::text, 'in_progress'::text]))
    AND sc.is_attended IS FALSE
    AND (
      sc.booking_id IS NULL
      OR b.status NOT IN (
        'completed'::public.booking_status,
        'cancelled'::public.booking_status,
        'rejected'::public.booking_status,
        'expired'::public.booking_status,
        'no_show'::public.booking_status
      )
    )
UNION ALL
 SELECT cr.id AS request_id,
    cr.lounge_id,
    cr.booking_id,
    cr.user_id,
    'client_request'::text AS request_type,
    cr.status,
    cr.is_attended,
    cr.is_read,
    cr.created_at,
    to_jsonb(cr.*) AS request_data
   FROM public.client_requests cr
     LEFT JOIN public.bookings b ON b.id = cr.booking_id
  WHERE (cr.status = ANY (ARRAY['pending'::text, 'in_progress'::text]))
    AND cr.is_attended IS FALSE
    AND (
      cr.booking_id IS NULL
      OR b.status NOT IN (
        'completed'::public.booking_status,
        'cancelled'::public.booking_status,
        'rejected'::public.booking_status,
        'expired'::public.booking_status,
        'no_show'::public.booking_status
      )
    )
UNION ALL
 SELECT bi.id AS request_id,
    b.lounge_id,
    bi.booking_id,
    b.user_id,
    'booking_item'::text AS request_type,
    bi.status,
    bi.is_attended,
    bi.is_read,
    bi.created_at,
    to_jsonb(bi.*) || jsonb_build_object('lounge_id', b.lounge_id, 'user_id', b.user_id) AS request_data
   FROM public.booking_items bi
     JOIN public.bookings b ON b.id = bi.booking_id
  WHERE (bi.status = ANY (ARRAY['pending'::text, 'in_progress'::text]))
    AND bi.is_attended IS FALSE
    AND b.status = 'in_progress'::public.booking_status;

REVOKE SELECT ON public.active_lounge_requests FROM PUBLIC, anon;

-- Primary paginated live-requests RPC:
-- - Filters out future pending/upcoming booking canteen orders until session start
-- - Excludes terminal bookings from all live request types
-- - Resolves authoritative customer name/phone and room name (never Anonymous)
-- - Includes active client_requests so the Dashboard does not need raw table fallback
-- - Excludes 0-price combo_component rows from display items while keeping combo_parent
CREATE OR REPLACE FUNCTION public.get_active_lounge_requests_page(
  p_lounge_id uuid,
  p_page integer DEFAULT 1,
  p_page_size integer DEFAULT 20
)
 RETURNS TABLE(data jsonb, total_count bigint, page integer, page_size integer)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_offset integer;
  v_total bigint := 0;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;
  PERFORM private.require_active_booking_actor();
  IF p_lounge_id IS NULL OR p_page IS NULL OR p_page < 1 OR p_page_size IS NULL OR p_page_size < 1 OR p_page_size > 100 THEN
    RAISE EXCEPTION 'Invalid lounge or pagination parameters' USING ERRCODE = '22023';
  END IF;
  IF public.is_super_admin() IS NOT TRUE AND private.is_lounge_member(p_lounge_id) IS NOT TRUE THEN
    RAISE EXCEPTION 'Not authorized for this lounge' USING ERRCODE = '42501';
  END IF;

  v_offset := (p_page - 1) * p_page_size;

  WITH combined_requests AS (
    SELECT sc.id
    FROM public.service_calls AS sc
    LEFT JOIN public.bookings AS b ON sc.booking_id = b.id
    WHERE (sc.lounge_id = p_lounge_id OR b.lounge_id = p_lounge_id)
      AND COALESCE(sc.status, 'pending') IN ('pending', 'new', 'in_progress', 'active')
      AND COALESCE(sc.is_attended, false) IS NOT TRUE
      AND COALESCE(sc.call_type, '') <> 'canteen_order'
      AND (
        sc.booking_id IS NULL
        OR b.status NOT IN (
          'completed'::public.booking_status,
          'cancelled'::public.booking_status,
          'rejected'::public.booking_status,
          'expired'::public.booking_status,
          'no_show'::public.booking_status
        )
      )
    UNION ALL
    SELECT co.id
    FROM public.canteen_orders AS co
    LEFT JOIN public.bookings AS b ON co.booking_id = b.id
    WHERE (co.lounge_id = p_lounge_id OR b.lounge_id = p_lounge_id)
      AND COALESCE(co.status, 'pending') IN ('pending', 'new', 'in_progress', 'active')
      AND COALESCE(co.is_attended, false) IS NOT TRUE
      AND (co.booking_id IS NULL OR b.status = 'in_progress'::public.booking_status)
    UNION ALL
    SELECT cr.id
    FROM public.client_requests AS cr
    LEFT JOIN public.bookings AS b ON cr.booking_id = b.id
    WHERE (cr.lounge_id = p_lounge_id OR b.lounge_id = p_lounge_id)
      AND COALESCE(cr.status, 'pending') IN ('pending', 'new', 'in_progress', 'active')
      AND COALESCE(cr.is_attended, false) IS NOT TRUE
      AND (
        cr.booking_id IS NULL
        OR b.status NOT IN (
          'completed'::public.booking_status,
          'cancelled'::public.booking_status,
          'rejected'::public.booking_status,
          'expired'::public.booking_status,
          'no_show'::public.booking_status
        )
      )
  )
  SELECT count(*) INTO v_total FROM combined_requests;

  RETURN QUERY
  WITH combined_requests AS (
    SELECT
      'sc_' || sc.id AS req_id,
      COALESCE(sc.lounge_id, b.lounge_id) AS req_lounge_id,
      sc.booking_id AS req_booking_id,
      COALESCE(sc.user_id, b.user_id) AS req_user_id,
      COALESCE(sc.room_id, b.room_id) AS req_room_id,
      'service_call'::text AS req_type,
      COALESCE(sc.call_type, sc.request_type, 'service_call') AS req_request_type,
      COALESCE(sc.note, sc.notes, 'طلب خدمة من العميل') AS req_message,
      COALESCE(sc.note, sc.notes, '') AS req_note,
      COALESCE(sc.status, 'pending') AS req_status,
      sc.created_at AS req_created_at,
      COALESCE(NULLIF(btrim(b.user_name), ''), NULLIF(btrim(p.full_name), ''), 'Walk-in Customer') AS req_user_name,
      COALESCE(NULLIF(btrim(b.user_phone), ''), NULLIF(btrim(p.phone), '')) AS req_user_phone,
      p.avatar_url AS req_user_avatar,
      COALESCE(NULLIF(btrim(r.name_ar), ''), NULLIF(btrim(r.name_en), ''), NULLIF(btrim(r.name), ''), NULLIF(btrim(b.room_name), ''), 'Room') AS req_room_name,
      0::numeric AS req_total_price,
      '[]'::jsonb AS req_items
    FROM public.service_calls AS sc
    LEFT JOIN public.bookings AS b ON sc.booking_id = b.id
    LEFT JOIN public.profiles AS p ON COALESCE(sc.user_id, b.user_id) = p.id
    LEFT JOIN public.rooms AS r ON COALESCE(sc.room_id, b.room_id) = r.id
    WHERE (sc.lounge_id = p_lounge_id OR b.lounge_id = p_lounge_id)
      AND COALESCE(sc.status, 'pending') IN ('pending', 'new', 'in_progress', 'active')
      AND COALESCE(sc.is_attended, false) IS NOT TRUE
      AND COALESCE(sc.call_type, '') <> 'canteen_order'
      AND (
        sc.booking_id IS NULL
        OR b.status NOT IN (
          'completed'::public.booking_status,
          'cancelled'::public.booking_status,
          'rejected'::public.booking_status,
          'expired'::public.booking_status,
          'no_show'::public.booking_status
        )
      )

    UNION ALL

    SELECT
      'canteen_' || co.id AS req_id,
      COALESCE(co.lounge_id, b.lounge_id) AS req_lounge_id,
      co.booking_id AS req_booking_id,
      COALESCE(co.user_id, b.user_id) AS req_user_id,
      b.room_id AS req_room_id,
      'canteen_order'::text AS req_type,
      'canteen'::text AS req_request_type,
      'طلب كافيتريا (' || COALESCE(co.total_price, 0)::text || ' ج.م)' AS req_message,
      COALESCE(co.note, co.notes, '') AS req_note,
      COALESCE(co.status, 'pending') AS req_status,
      co.created_at AS req_created_at,
      COALESCE(NULLIF(btrim(b.user_name), ''), NULLIF(btrim(p.full_name), ''), 'Walk-in Customer') AS req_user_name,
      COALESCE(NULLIF(btrim(b.user_phone), ''), NULLIF(btrim(p.phone), '')) AS req_user_phone,
      p.avatar_url AS req_user_avatar,
      COALESCE(NULLIF(btrim(r.name_ar), ''), NULLIF(btrim(r.name_en), ''), NULLIF(btrim(r.name), ''), NULLIF(btrim(b.room_name), ''), 'Room') AS req_room_name,
      COALESCE(co.total_price, 0) AS req_total_price,
      COALESCE(
        (
          SELECT jsonb_agg(jsonb_build_object(
            'id', coi.id,
            'extra_id', coi.extra_id,
            'combo_id', coi.combo_id,
            'name', coi.item_name,
            'quantity', coi.quantity,
            'price', coi.unit_price,
            'unit_price', coi.unit_price,
            'total_price', coi.total_price,
            'line_kind', coi.line_kind
          ) ORDER BY coi.created_at, coi.id)
          FROM public.canteen_order_items AS coi
          WHERE coi.order_id = co.id
            AND COALESCE(coi.line_kind, 'item') <> 'combo_component'
        ),
        CASE WHEN jsonb_typeof(co.items) = 'array' THEN co.items ELSE '[]'::jsonb END
      ) AS req_items
    FROM public.canteen_orders AS co
    LEFT JOIN public.bookings AS b ON co.booking_id = b.id
    LEFT JOIN public.profiles AS p ON COALESCE(co.user_id, b.user_id) = p.id
    LEFT JOIN public.rooms AS r ON b.room_id = r.id
    WHERE (co.lounge_id = p_lounge_id OR b.lounge_id = p_lounge_id)
      AND COALESCE(co.status, 'pending') IN ('pending', 'new', 'in_progress', 'active')
      AND COALESCE(co.is_attended, false) IS NOT TRUE
      AND (co.booking_id IS NULL OR b.status = 'in_progress'::public.booking_status)

    UNION ALL

    SELECT
      'req_' || cr.id AS req_id,
      COALESCE(cr.lounge_id, b.lounge_id) AS req_lounge_id,
      cr.booking_id AS req_booking_id,
      COALESCE(cr.user_id, b.user_id) AS req_user_id,
      b.room_id AS req_room_id,
      COALESCE(NULLIF(btrim(cr.type), ''), 'assistance') AS req_type,
      COALESCE(NULLIF(btrim(cr.type), ''), 'assistance') AS req_request_type,
      COALESCE(NULLIF(btrim(cr.notes), ''), 'طلب من العميل') AS req_message,
      COALESCE(cr.notes, '') AS req_note,
      COALESCE(cr.status, 'pending') AS req_status,
      cr.created_at AS req_created_at,
      COALESCE(NULLIF(btrim(b.user_name), ''), NULLIF(btrim(p.full_name), ''), 'Walk-in Customer') AS req_user_name,
      COALESCE(NULLIF(btrim(b.user_phone), ''), NULLIF(btrim(p.phone), '')) AS req_user_phone,
      p.avatar_url AS req_user_avatar,
      COALESCE(NULLIF(btrim(r.name_ar), ''), NULLIF(btrim(r.name_en), ''), NULLIF(btrim(r.name), ''), NULLIF(btrim(b.room_name), ''), 'Room') AS req_room_name,
      0::numeric AS req_total_price,
      '[]'::jsonb AS req_items
    FROM public.client_requests AS cr
    LEFT JOIN public.bookings AS b ON cr.booking_id = b.id
    LEFT JOIN public.profiles AS p ON COALESCE(cr.user_id, b.user_id) = p.id
    LEFT JOIN public.rooms AS r ON b.room_id = r.id
    WHERE (cr.lounge_id = p_lounge_id OR b.lounge_id = p_lounge_id)
      AND COALESCE(cr.status, 'pending') IN ('pending', 'new', 'in_progress', 'active')
      AND COALESCE(cr.is_attended, false) IS NOT TRUE
      AND (
        cr.booking_id IS NULL
        OR b.status NOT IN (
          'completed'::public.booking_status,
          'cancelled'::public.booking_status,
          'rejected'::public.booking_status,
          'expired'::public.booking_status,
          'no_show'::public.booking_status
        )
      )
  )
  SELECT
    jsonb_build_object(
      'id', cr.req_id,
      'lounge_id', cr.req_lounge_id,
      'booking_id', cr.req_booking_id,
      'user_id', cr.req_user_id,
      'room_id', cr.req_room_id,
      'type', cr.req_type,
      'request_type', cr.req_request_type,
      'message', cr.req_message,
      'note', cr.req_note,
      'status', cr.req_status,
      'created_at', cr.req_created_at,
      'user_name', cr.req_user_name,
      'user_phone', cr.req_user_phone,
      'user_avatar', cr.req_user_avatar,
      'room_name', cr.req_room_name,
      'total_price', cr.req_total_price,
      'items', cr.req_items
    ),
    v_total,
    p_page,
    p_page_size
  FROM combined_requests AS cr
  ORDER BY cr.req_created_at DESC
  LIMIT p_page_size OFFSET v_offset;
END;
$function$;

REVOKE EXECUTE ON FUNCTION public.get_active_lounge_requests_page(uuid, integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_active_lounge_requests_page(uuid, integer, integer) TO authenticated;

-- Guard resolve_live_request so cancelled canteen orders or orders belonging to
-- non-active (pending/upcoming/cancelled/rejected/expired/no_show) bookings cannot
-- be falsely marked attended/completed.
CREATE OR REPLACE FUNCTION public.resolve_live_request(p_request_type text, p_request_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_type text := lower(btrim(COALESCE(p_request_type, '')));
  v_lounge_id uuid;
  v_booking_id uuid;
  v_order_status text;
  v_booking_status public.booking_status;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;

  PERFORM private.require_active_booking_actor();

  IF p_request_id IS NULL THEN
    RAISE EXCEPTION 'Request id is required' USING ERRCODE = '22023';
  END IF;

  IF v_type IN ('canteen', 'canteen_order') THEN
    SELECT co.lounge_id, co.booking_id, co.status, b.status
    INTO v_lounge_id, v_booking_id, v_order_status, v_booking_status
    FROM public.canteen_orders AS co
    LEFT JOIN public.bookings AS b ON b.id = co.booking_id
    WHERE co.id = p_request_id
    FOR UPDATE OF co;

    IF NOT FOUND THEN
      RAISE EXCEPTION 'Canteen order not found' USING ERRCODE = 'P0002';
    END IF;

    IF public.is_super_admin() IS NOT TRUE
       AND public.has_lounge_permission(v_lounge_id, 'sessions_control') IS NOT TRUE THEN
      RAISE EXCEPTION 'Not authorized' USING ERRCODE = '42501';
    END IF;

    IF COALESCE(v_order_status, '') = 'cancelled' THEN
      RAISE EXCEPTION 'CANTEEN_ORDER_CANCELLED' USING ERRCODE = '55000';
    END IF;

    IF v_booking_id IS NOT NULL
       AND v_booking_status IS DISTINCT FROM 'in_progress'::public.booking_status THEN
      RAISE EXCEPTION 'CANTEEN_ORDER_BOOKING_NOT_ACTIVE' USING ERRCODE = '55000';
    END IF;

    UPDATE public.canteen_orders
    SET status = 'completed',
        is_attended = true,
        is_read = true,
        updated_at = now()
    WHERE id = p_request_id;

  ELSIF v_type IN ('service', 'service_call', 'call_staff') THEN
    SELECT COALESCE(sc.lounge_id, b.lounge_id), sc.booking_id
    INTO v_lounge_id, v_booking_id
    FROM public.service_calls AS sc
    LEFT JOIN public.bookings AS b ON b.id = sc.booking_id
    WHERE sc.id = p_request_id
    FOR UPDATE OF sc;

    IF NOT FOUND THEN
      RAISE EXCEPTION 'Service call not found' USING ERRCODE = 'P0002';
    END IF;

    IF public.is_super_admin() IS NOT TRUE
       AND public.has_lounge_permission(v_lounge_id, 'sessions_control') IS NOT TRUE THEN
      RAISE EXCEPTION 'Not authorized' USING ERRCODE = '42501';
    END IF;

    IF v_booking_id IS NOT NULL AND NOT EXISTS (
      SELECT FROM public.bookings b WHERE b.id = v_booking_id
        AND b.lounge_id = v_lounge_id AND b.status IN ('pending','upcoming','in_progress')
    ) THEN
      RAISE EXCEPTION 'REQUEST_BOOKING_CLOSED' USING ERRCODE = '55000';
    END IF;

    UPDATE public.service_calls
    SET status = 'resolved',
        is_attended = true,
        is_read = true,
        updated_at = now()
    WHERE id = p_request_id;

  ELSIF v_type IN ('request', 'client_request') THEN
    SELECT cr.lounge_id, cr.booking_id
    INTO v_lounge_id, v_booking_id
    FROM public.client_requests AS cr
    WHERE cr.id = p_request_id
    FOR UPDATE;

    IF NOT FOUND THEN
      RAISE EXCEPTION 'Client request not found' USING ERRCODE = 'P0002';
    END IF;

    IF public.is_super_admin() IS NOT TRUE
       AND public.has_lounge_permission(v_lounge_id, 'sessions_control') IS NOT TRUE THEN
      RAISE EXCEPTION 'Not authorized' USING ERRCODE = '42501';
    END IF;

    IF v_booking_id IS NOT NULL AND NOT EXISTS (
      SELECT FROM public.bookings b WHERE b.id = v_booking_id
        AND b.lounge_id = v_lounge_id AND b.status IN ('pending','upcoming','in_progress')
    ) THEN
      RAISE EXCEPTION 'REQUEST_BOOKING_CLOSED' USING ERRCODE = '55000';
    END IF;

    UPDATE public.client_requests
    SET status = 'resolved',
        is_attended = true,
        is_read = true
    WHERE id = p_request_id;

  ELSE
    RAISE EXCEPTION 'Unsupported request type' USING ERRCODE = '22023';
  END IF;

  RETURN jsonb_build_object(
    'success', true,
    'request_type', v_type,
    'request_id', p_request_id,
    'lounge_id', v_lounge_id,
    'booking_id', v_booking_id
  );
END;
$function$;

REVOKE EXECUTE ON FUNCTION public.resolve_live_request(text, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.resolve_live_request(text, uuid) TO authenticated;
