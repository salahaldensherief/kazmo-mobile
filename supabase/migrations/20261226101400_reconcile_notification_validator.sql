-- Older isolated stacks still have a static allow-list. Keep the same
-- canonical validator as the December notifications migration.
BEGIN;
ALTER TABLE public.notifications DROP CONSTRAINT IF EXISTS notifications_type_check;
ALTER TABLE public.notifications ADD CONSTRAINT notifications_type_check
  CHECK (public.is_allowed_notification_type(type)) NOT VALID;
ALTER TABLE public.notifications VALIDATE CONSTRAINT notifications_type_check;
COMMIT;
