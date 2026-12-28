-- Disposable empty Postgres only. Run from repository root via psql -X -v ON_ERROR_STOP=1.
begin;
create role anon;
create role authenticated;
create schema private;
create schema auth;
create function auth.uid() returns uuid language sql as $$select '00000000-0000-0000-0000-000000000001'::uuid$$;
create table lounges(id uuid,allow_cash_payment boolean default true,require_prepaid_first_time boolean,no_show_grace_minutes int default 15,vodafone_cash_number text default 'test',wallet_number text,instapay_account text,instapay_handle text,require_deposit_for_future boolean default false);
create type booking_status as enum ('pending','upcoming','in_progress','completed','no_show','cancelled');
create table bookings(id uuid default gen_random_uuid(),user_id uuid default auth.uid(),lounge_id uuid,date date default current_date,start_time time default '12:00',start_at time,status booking_status default 'pending',payment_method text default 'cash',payment_status text,deposit_paid boolean,no_show_recorded_at timestamptz,updated_at timestamptz default now(),is_open_time boolean,sender_wallet_phone text,selected_activity_id uuid,is_first_booking boolean,deposit_required boolean,pricing_snapshot jsonb);
create table private.activity_checkout_quotes(id uuid default gen_random_uuid(),user_id uuid,hold_token uuid,quote jsonb);
create function public.max_active_bookings_per_player() returns integer language sql as $$select 10$$;
create function private.require_active_booking_actor() returns boolean language sql as $$select true$$;
create function public.get_player_lounge_credit_balance(uuid,uuid) returns numeric language sql as $$select 0$$;
create function private.build_my_booking_checkout_quote(uuid,uuid,jsonb,jsonb,text) returns jsonb language sql as $$select jsonb_build_object('lounge_id',$2,'rooms',$3,'reservation_deposit',jsonb_build_object('required',false))$$;
create function private.checkout_reservation_deposit(jsonb) returns jsonb language sql as $$select '{}'::jsonb$$;
CREATE OR REPLACE FUNCTION public.count_completed_lounge_bookings(p_user_id uuid, p_lounge_id uuid)
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT CASE WHEN p_user_id IS NULL OR p_lounge_id IS NULL THEN 0
    ELSE COALESCE((SELECT count(DISTINCT (b.date + COALESCE(b.start_time, b.start_at)))::integer FROM public.bookings b WHERE b.user_id = p_user_id AND b.lounge_id = p_lounge_id AND b.status = 'completed'::public.booking_status), 0)
  END;
$function$
;
\i supabase/migrations/20261228091000_cash_trust.sql
create trigger cash_policy before insert or update of payment_method on bookings for each row execute function validate_booking_payment_policy();
do $$
declare
 a uuid:=gen_random_uuid(); b uuid:=gen_random_uuid(); u uuid:=auth.uid(); q jsonb;
begin
 insert into lounges(id) values(a),(b);
 q:=quote_my_booking_checkout(a,'[{}]');
 assert (q->>'cash_available')::boolean;
 insert into bookings(lounge_id) values(a);
 update bookings set payment_method='cash';
 begin
 insert into bookings(lounge_id) values(b);
 raise exception 'cap missing';
 exception when raise_exception then assert sqlerrm='CASH_ACTIVE_BOOKING_LIMIT_REACHED'; end;
 begin
 perform private.evaluate_player_cash_eligibility(u,a,2,null,true);
 raise exception 'multi missing';
 exception when raise_exception then assert sqlerrm='CASH_MULTI_ROOM_REQUIRES_DEPOSIT'; end;
 update bookings set status='no_show',no_show_recorded_at=now()-interval '6 days';
 q:=quote_my_booking_checkout(b,'[{}]');
 assert q->>'cash_trust_status'='warned' and (q->>'cash_available')::boolean;
 insert into bookings(lounge_id,status,no_show_recorded_at) values(a,'no_show',now()-interval '4 days');
 begin
 insert into bookings(lounge_id) values(b);
 raise exception 'strike missing';
 exception when raise_exception then assert sqlerrm='NO_SHOW_DEPOSIT_REQUIRED'; end;
 insert into bookings(lounge_id,status,date,payment_method,sender_wallet_phone)
 values(a,'completed',current_date-2,'manual_transfer','test'),(a,'completed',current_date-2,'manual_transfer','test');
 assert quote_my_booking_checkout(b,'[{}]')->>'remaining_bookings_for_cash'='1';
 insert into bookings(lounge_id,status,date,payment_method,sender_wallet_phone) values(a,'completed',current_date-1,'manual_transfer','test');
 assert quote_my_booking_checkout(b,'[{}]')->>'cash_trust_status'='trusted';
 update lounges set require_prepaid_first_time=true where id=a;
 assert quote_my_booking_checkout(a,'[{}]')->>'cash_block_reason'='CASH_REQUIRES_COMPLETED_BOOKINGS';
 insert into bookings(lounge_id,status,date,payment_method,sender_wallet_phone) values(a,'completed',current_date-3,'manual_transfer','test');
 assert (quote_my_booking_checkout(a,'[{}]')->>'cash_available')::boolean;
 update lounges set allow_cash_payment=false where id=a;
 assert quote_my_booking_checkout(a,'[{}]')->>'cash_block_reason'='CASH_PAYMENT_DISABLED';
 assert quote_my_booking_checkout(b,'[{"activity_id":"test"}]')->>'activity_quote_id' is not null;
 insert into bookings(lounge_id,selected_activity_id,payment_method) values(b,gen_random_uuid(),'manual_transfer');
 assert not has_function_privilege('authenticated','private.evaluate_player_cash_eligibility(uuid,uuid,integer,uuid,boolean)','EXECUTE');
end $$;
rollback;
