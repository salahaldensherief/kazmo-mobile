BEGIN;
-- Direct reads use the player's existing RLS policy. Definer checkout functions
-- retain their owner privileges when computing a verified debit.
ALTER FUNCTION public.get_player_lounge_credit_balance(uuid,uuid) SECURITY INVOKER;
REVOKE ALL ON public.lounge_credit_ledger, public.customer_refund_requests FROM PUBLIC,anon,authenticated;
GRANT SELECT ON public.lounge_credit_ledger,public.customer_refund_requests TO authenticated;
REVOKE EXECUTE ON FUNCTION public.apply_player_lounge_credit_to_booking(uuid,uuid,uuid,numeric)
  FROM PUBLIC,anon,authenticated;
REVOKE EXECUTE ON FUNCTION public.get_player_lounge_credit_balance(uuid,uuid) FROM PUBLIC,anon;
COMMIT;
