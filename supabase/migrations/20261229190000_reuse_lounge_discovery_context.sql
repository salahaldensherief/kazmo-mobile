-- Dev discovery contract only. A database without the activity helpers, or
-- with different pricing semantics, must not receive this replacement.
BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '30s';

DO $migration$
DECLARE
  target regprocedure :=
    'public.discover_lounges(numeric,numeric,text,text,uuid[],text,boolean,integer,integer,numeric)'::regprocedure;
  definition text;
  wrapper text;
  old_cte constant text := $old$  paged_with_price AS (
    SELECT
      r.*,
      public.get_lounge_activity_starting_price(
        r.id,
        p_category_ids,
        p_search_query
      ) AS min_price_per_hour,
      public.get_lounge_activity_discovery_context(
        r.id,
        p_category_ids,
        p_search_query
      )->'activity_ids' AS discovery_activity_ids
    FROM ranked AS r
  )$old$;
  -- This fence is after ranking and pagination. Without it, expression
  -- inlining can repeat the room query for each reference in the JSON.
  new_cte constant text := $new$  page_context AS MATERIALIZED (
    SELECT r AS lounge,
      public.get_lounge_activity_discovery_context(
        r.id, p_category_ids, p_search_query
      ) AS activity
    FROM ranked AS r
  ),
  paged_with_price AS (
    SELECT (c.lounge).*,
      (c.activity->>'starting_price')::numeric AS min_price_per_hour,
      c.activity->'activity_ids' AS discovery_activity_ids
    FROM page_context AS c
  )$new$;
BEGIN
  SELECT regexp_replace(prosrc, '[[:space:]]+', '', 'g') INTO wrapper
    FROM pg_proc
    WHERE oid = 'public.get_lounge_activity_starting_price(uuid,uuid[],text)'::regprocedure
      AND NOT prosecdef AND provolatile = 's';
  IF wrapper IS DISTINCT FROM
    $price$SELECT(public.get_lounge_activity_discovery_context(p_lounge_id,p_category_ids,p_search_query)->>'starting_price')::numeric;$price$
  THEN
    RAISE EXCEPTION 'Unexpected discovery price wrapper';
  END IF;
  SELECT replace(pg_get_functiondef(oid), chr(13), '') INTO definition
    FROM pg_proc WHERE oid = target AND NOT prosecdef AND provolatile = 's';
  IF cardinality(string_to_array(definition, old_cte)) IS DISTINCT FROM 2 THEN
    RAISE EXCEPTION 'Unexpected discovery definition';
  END IF;
  EXECUTE replace(definition, old_cte, new_cte);
END
$migration$;

COMMIT;
