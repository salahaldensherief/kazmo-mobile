-- Safe public participant count RPC for tournaments (exposes ONLY aggregate counts, zero PII).
CREATE OR REPLACE FUNCTION public.get_tournament_participant_counts(
  p_tournament_ids uuid[]
)
RETURNS TABLE(
  tournament_id uuid,
  registered_count integer
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
SET row_security = off
AS $$
  SELECT
    tp.tournament_id,
    count(*)::integer AS registered_count
  FROM public.tournament_participants AS tp
  WHERE tp.tournament_id = ANY(COALESCE(p_tournament_ids, ARRAY[]::uuid[]))
    AND tp.registration_status IN ('pending_payment', 'confirmed', 'checked_in', 'eliminated')
  GROUP BY tp.tournament_id;
$$;

REVOKE EXECUTE ON FUNCTION public.get_tournament_participant_counts(uuid[]) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_tournament_participant_counts(uuid[]) TO anon, authenticated, service_role;
