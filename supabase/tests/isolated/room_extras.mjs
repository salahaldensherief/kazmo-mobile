// Run from the mobile repo with @electric-sql/pglite installed in a temporary directory.
import {readFileSync} from 'node:fs';
import {createRequire} from 'node:module';
import {resolve} from 'node:path';
const {PGlite}=createRequire(resolve(process.argv[2] ?? '.', 'package.json'))('@electric-sql/pglite');
const read=p=>readFileSync('supabase/'+p,'utf8').replaceAll('\r','');
const cash=read('tests/isolated/cash_trust.sql').replace(/\\i supabase\/(.*)/,(_,p)=>read(p));
const extract=(file,name,tag)=>{
 const source=read('migrations/'+file+'.sql');
 const start=source.indexOf('CREATE OR REPLACE FUNCTION '+name+'(');
 const end=source.indexOf(tag+';',start);
 if(start<0||end<0)throw Error(name);
 return source.slice(start,end+tag.length+1);
};
const functions=[
 extract('20261207120300_active_session_details_and_canteen_addons_total','public.place_canteen_order','$function$'),
 extract('20261224150000_deposit_applies_to_every_prepaid_booking','private.checkout_reservation_deposit','$body$'),
 read('migrations/20261228180000_room_checkout_extras.sql')
].join('\n');
const db=new PGlite();
try{
 await db.exec(cash);
 console.log('cash trust PASS');
 await db.exec(cash.slice(0,cash.indexOf('do $$\ndeclare\n a uuid'))+read('tests/isolated/room_extras.sql').replace('-- FUNCTIONS',()=>functions));
 console.log('room extras PASS');
}catch(e){console.error(e.message,e.where,e.internalQuery?.slice(0,200));process.exitCode=1}
finally{await db.close()}
