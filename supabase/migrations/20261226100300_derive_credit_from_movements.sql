BEGIN;
-- UUID order has no accounting meaning. Include every movement in the snapshot.
CREATE OR REPLACE FUNCTION public.get_player_lounge_credit_balance(p_user_id uuid,p_lounge_id uuid)
RETURNS numeric LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $$
  SELECT coalesce(sum(delta_amount),0)
  FROM public.lounge_credit_ledger WHERE user_id=p_user_id AND lounge_id=p_lounge_id;
$$;
COMMIT;
