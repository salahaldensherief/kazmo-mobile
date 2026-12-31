-- Run via room_extras.mjs in an empty PGlite database, inside the fixture transaction.
alter table lounges add timezone text default 'Africa/Cairo',add future_deposit_percentage numeric default 20;
alter table bookings add room_id uuid,add end_time time,add room_price numeric,add addons_price numeric,add addons_total numeric,add total_price numeric,add user_name text,add user_phone text,add room_name text,add duration_minutes int,add play_mode text,add extra_controllers int,add discount_amount numeric,add discount_percentage numeric,add discount_reason text,add receipt_url text,add transaction_reference text,add applied_voucher_code text,add credit_applied numeric default 0,add deposit_amount numeric;
create table profiles(id uuid,full_name text,phone text);
create table booking_holds(hold_token uuid,user_id uuid,released_at timestamptz,expires_at timestamptz);
create table extras(id uuid primary key,lounge_id uuid,price numeric,track_stock boolean default true,stock_quantity int default 10,is_active boolean default true,is_available boolean default true,name text default 'Drink',name_ar text,name_en text);
create table canteen_combos(id uuid,name_ar text,name_en text,price numeric);
create table canteen_combo_items(combo_id uuid,extra_id uuid);
create table upsell_rules(id uuid,discount_percent numeric);
create table booking_items(booking_id uuid,extra_id uuid,product_id uuid,quantity int,unit_price numeric,total_price numeric,price numeric,name text,status text);
create table canteen_orders(id uuid,booking_id uuid,lounge_id uuid,user_id uuid,shift_id uuid,items jsonb,total_price numeric,status text,note text,notes text);
create table canteen_order_items(id uuid,order_id uuid,extra_id uuid,combo_id uuid,upsell_rule_id uuid,item_name text,quantity int,unit_price numeric,total_price numeric,line_kind text);
create function private.can_operate_playspot_lounge(uuid) returns boolean language sql as $$select false$$;
create function private.get_canteen_upsell_suggestions(uuid,boolean) returns jsonb language sql as $$select '[]'::jsonb$$;
create function public.consume_voucher_by_code(text,uuid) returns boolean language sql as $$select true$$;
create function public.apply_player_lounge_credit_to_booking(uuid,uuid,uuid,numeric) returns jsonb language sql as $$select '{}'::jsonb$$;
create function private.reservation_deposit_amount(numeric,boolean,numeric) returns numeric language sql as $$select case when $2 then round($1*$3/100,2) else 0 end$$;
create function fixture_total() returns trigger language plpgsql as $$begin
 new.total_price:=greatest(0,new.room_price+new.addons_total-new.discount_amount);
 return new;
end$$;
create trigger total before insert or update on bookings for each row execute function fixture_total();
-- Stub hold pricing only. Extras are priced from fixture inventory.
create or replace function private.build_my_booking_checkout_quote(uuid,uuid,jsonb,jsonb,text)
returns jsonb language sql as $$
 select jsonb_build_object('lounge_id',$2,'rooms',$3,'start_at','2030-01-01 12:00','end_at','2030-01-01 13:00','duration_minutes',60,
 'voucher_discount',130,'final_total',120,'extras_total',50,
 'extras',(select jsonb_agg(jsonb_build_object('extra_id',e.id,'quantity',i->'quantity','total_price',e.price*(i->>'quantity')::int) order by ord)
 from jsonb_array_elements($4) with ordinality items(i,ord) join public.extras e on e.id=(i->>'extra_id')::uuid))
$$;
-- FUNCTIONS
do $$
declare
 l uuid:=gen_random_uuid(); a uuid:=gen_random_uuid(); b uuid:=gen_random_uuid();
 x uuid:=gen_random_uuid(); y uuid:=gen_random_uuid();
 rooms jsonb:=jsonb_build_array(jsonb_build_object('room_id',a,'original_subtotal',100,'discounted_subtotal',100),jsonb_build_object('room_id',b,'original_subtotal',100,'discounted_subtotal',100));
 items jsonb:=jsonb_build_array(jsonb_build_object('room_id',b,'extra_id',y,'quantity',1),jsonb_build_object('room_id',a,'extra_id',x,'quantity',2));
 q jsonb;
begin
 insert into lounges(id,require_deposit_for_future) values(l,true);
 insert into extras(id,lounge_id,price) values(x,l,10),(y,l,30);
 insert into booking_holds values(l,auth.uid(),null,now()+interval '1 hour');
 begin
 perform quote_my_booking_checkout(l,rooms,jsonb_set(items,'{0,room_id}',to_jsonb(l)));
 raise exception 'foreign room accepted';
 exception when invalid_parameter_value then assert sqlerrm='INVALID_EXTRA_ROOM';end;
 assert not has_function_privilege('authenticated','private.build_my_booking_checkout_quote(uuid,uuid,jsonb,jsonb,text)','execute');
 begin
 perform quote_my_booking_checkout(l,rooms,jsonb_set(jsonb_set(items,'{0,extra_id}',to_jsonb(x)),'{0,quantity}','9'));
 raise exception 'shared inventory overbooked';
 exception when check_violation then assert sqlerrm='Extra has insufficient stock';end;
 begin
 perform create_my_booking_checkout(l,rooms,jsonb_set(items,'{1,quantity}','3'),'SAVE','manual_transfer','fixture');
 raise exception 'mismatched price accepted';
 exception when others then
 assert sqlerrm like '%PRICE_CHANGED%',sqlerrm;
 end;
 assert not exists(select from bookings);
 assert not exists(select from canteen_orders);
 assert (select stock_quantity=10 from extras where id=x);
 q:=quote_my_booking_checkout(l,rooms,items #- '{0,room_id}');
 assert (q#>>'{extras,0,room_id}')::uuid=a;
 q:=quote_my_booking_checkout(l,rooms,items,'SAVE');
 assert q->>'cash_block_reason'='CASH_MULTI_ROOM_REQUIRES_DEPOSIT';
 assert (q#>>'{reservation_deposit,bookings,1,amount}')::numeric=24;
 q:=create_my_booking_checkout(l,rooms,items,'SAVE','manual_transfer','fixture');
 assert (select count(*)=2 from canteen_orders);
 assert exists(select from bookings t join canteen_orders o on o.booking_id=t.id where t.room_id=a and t.discount_amount=120 and t.total_price=0 and o.total_price=20 and (o.items#>>'{0,extra_id}')::uuid=x);
 assert exists(select from bookings t join canteen_orders o on o.booking_id=t.id where t.room_id=b and t.discount_amount=10 and t.total_price=120 and t.deposit_amount=24 and o.total_price=30 and (o.items#>>'{0,extra_id}')::uuid=y);
 assert (select stock_quantity=8 from extras where id=x);
end$$;
rollback;
