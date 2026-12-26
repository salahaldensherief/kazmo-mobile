-- Some isolated upgrades already have canonical movements but lack the
-- November read RPCs. Install only their private reconciliation dependency.
BEGIN;
DO $dependency$
BEGIN
  IF to_regclass('private.booking_money_movements') IS NULL THEN
    RAISE EXCEPTION 'Canonical booking movements required before refunds';
  END IF;
  IF to_regprocedure('private.booking_financial_amounts(uuid)') IS NULL THEN
CREATE FUNCTION private.booking_financial_amounts(p_booking_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_b public.bookings%ROWTYPE;
  v_p public.payments%ROWTYPE;
  v_mov_count bigint := 0;
  v_gross_minor bigint := 0;
  v_refunded_minor bigint := 0;
  v_net_minor bigint := 0;
  v_shift_cash_minor bigint := 0;
  v_total_minor bigint := 0;
  v_confirmed boolean := false;
  v_collected_minor bigint := NULL;
  v_due_minor bigint := NULL;
BEGIN
  SELECT * INTO v_b FROM public.bookings WHERE id = p_booking_id;
  IF NOT FOUND THEN
    RETURN jsonb_build_object(
      'financial_amounts_confirmed', false,
      'net_collected_minor', NULL,
      'gross_collected_minor', NULL,
      'total_refunded_minor', NULL,
      'balance_due_minor', NULL
    );
  END IF;

  SELECT * INTO v_p FROM public.payments WHERE booking_id = v_b.id;

  SELECT
    count(*) FILTER (WHERE m.movement_type = 'collection'),
    COALESCE(sum(m.amount_minor) FILTER (WHERE m.movement_type = 'collection'), 0),
    COALESCE(-sum(m.amount_minor) FILTER (WHERE m.movement_type = 'refund'), 0),
    COALESCE(sum(m.amount_minor), 0)
  INTO v_mov_count, v_gross_minor, v_refunded_minor, v_net_minor
  FROM private.booking_money_movements m
  WHERE m.booking_id = v_b.id;

  IF v_mov_count > 0 THEN
    IF v_p.id IS NOT NULL
      AND v_p.lounge_id IS NOT DISTINCT FROM v_b.lounge_id
      AND v_p.status IN ('completed', 'refunded')
      AND v_p.amount IS NOT NULL AND v_p.amount >= 0
      AND v_p.amount = round(v_p.amount, 2)
      AND round(v_p.amount * 100)::bigint = v_net_minor
      AND v_net_minor >= 0
      AND ((v_p.status = 'refunded' AND v_net_minor = 0)
        OR (v_p.status = 'completed' AND (v_net_minor > 0 OR v_gross_minor = 0)))
    THEN
      v_confirmed := true;
      v_collected_minor := v_net_minor;
    END IF;
  ELSIF v_p.id IS NOT NULL THEN
    SELECT COALESCE(round(sum(sp.amount) * 100)::bigint, 0)
    INTO v_shift_cash_minor
    FROM public.shift_payments sp
    WHERE sp.booking_id = v_b.id
      AND sp.lounge_id = v_b.lounge_id
      AND sp.payment_method = 'cash';

    IF v_p.status = 'completed'
      AND v_p.lounge_id IS NOT DISTINCT FROM v_b.lounge_id
      AND v_p.amount IS NOT NULL AND v_p.amount >= 0
      AND v_p.amount = round(v_p.amount, 2)
      AND (v_p.payment_method IS DISTINCT FROM 'cash' OR round(v_p.amount * 100)::bigint = v_shift_cash_minor)
    THEN
      v_confirmed := true;
      v_gross_minor := round(v_p.amount * 100)::bigint;
      v_refunded_minor := 0;
      v_collected_minor := v_gross_minor;
    END IF;
  ELSE
    SELECT COALESCE(round(sum(sp.amount) * 100)::bigint, 0)
    INTO v_shift_cash_minor
    FROM public.shift_payments sp
    WHERE sp.booking_id = v_b.id
      AND sp.lounge_id = v_b.lounge_id;

    IF v_b.payment_status = 'unpaid'
      AND v_shift_cash_minor = 0
      AND NOT COALESCE(v_b.deposit_paid, false)
    THEN
      v_confirmed := true;
      v_gross_minor := 0;
      v_refunded_minor := 0;
      v_collected_minor := 0;
    END IF;
  END IF;

  IF v_confirmed THEN
    IF v_b.is_open_time IS TRUE AND v_b.status::text = 'in_progress' THEN
      v_due_minor := NULL;
    ELSIF v_b.status::text IN ('cancelled', 'rejected') OR v_b.payment_status = 'refunded' THEN
      v_due_minor := 0;
    ELSIF v_b.total_price IS NOT NULL
      AND v_b.total_price >= 0
      AND v_b.total_price::text NOT IN ('NaN', 'Infinity', '-Infinity')
    THEN
      v_total_minor := round(v_b.total_price * 100)::bigint;
      v_due_minor := GREATEST(v_total_minor - v_collected_minor, 0);
    END IF;
  ELSE
    v_gross_minor := NULL;
    v_refunded_minor := NULL;
    v_collected_minor := NULL;
    v_due_minor := NULL;
  END IF;

  RETURN jsonb_build_object(
    'financial_amounts_confirmed', v_confirmed,
    'net_collected_minor', v_collected_minor,
    'gross_collected_minor', v_gross_minor,
    'total_refunded_minor', v_refunded_minor,
    'balance_due_minor', v_due_minor
  );
END;
$function$;
  END IF;
END;
$dependency$;
REVOKE ALL ON FUNCTION private.booking_financial_amounts(uuid) FROM PUBLIC, anon, authenticated;
COMMIT;
