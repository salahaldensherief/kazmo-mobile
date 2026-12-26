BEGIN;
CREATE OR REPLACE FUNCTION public.enforce_cash_booking_approval()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
  IF TG_OP='INSERT' AND NEW.payment_method='cash' THEN
    NEW.payment_status := 'unpaid';
    IF NEW.is_open_time IS TRUE AND NEW.status='in_progress' THEN
      IF NEW.open_time_started_at IS NULL OR NOT (
        public.is_super_admin() IS TRUE OR (
          public.has_lounge_permission(NEW.lounge_id,'sessions_control') IS TRUE AND
          public.has_lounge_permission(NEW.lounge_id,'bookings.manage') IS TRUE
        )
      ) THEN
        RAISE EXCEPTION 'CASH_BOOKING_APPROVAL_REQUIRED' USING ERRCODE='42501';
      END IF;
    ELSE
      NEW.status := 'pending';
    END IF;
  ELSIF TG_OP='UPDATE' AND (NEW.payment_method='cash' OR OLD.payment_method='cash')
      AND auth.role() IS DISTINCT FROM 'service_role' AND public.is_super_admin() IS NOT TRUE THEN
    IF (NEW.payment_status='paid' AND (OLD.payment_status IS DISTINCT FROM NEW.payment_status
          OR OLD.payment_method IS DISTINCT FROM NEW.payment_method))
       AND public.has_lounge_permission(NEW.lounge_id,'billing_checkout') IS NOT TRUE THEN
      RAISE EXCEPTION 'CASH_BOOKING_APPROVAL_REQUIRED' USING ERRCODE='42501';
    END IF;
    IF NEW.status IN ('upcoming','in_progress','completed')
       AND (OLD.status IS DISTINCT FROM NEW.status OR OLD.payment_method IS DISTINCT FROM NEW.payment_method)
       AND public.has_lounge_permission(NEW.lounge_id,'sessions_control') IS NOT TRUE
       AND NOT (NEW.status='upcoming' AND (
          public.has_lounge_permission(NEW.lounge_id,'bookings_create') IS TRUE OR
          public.has_lounge_permission(NEW.lounge_id,'billing_checkout') IS TRUE OR
          public.has_lounge_permission(NEW.lounge_id,'bookings.manage') IS TRUE)) THEN
      RAISE EXCEPTION 'CASH_BOOKING_APPROVAL_REQUIRED' USING ERRCODE='42501';
    END IF;
  END IF;
  RETURN NEW;
END;
$function$;
COMMIT;
