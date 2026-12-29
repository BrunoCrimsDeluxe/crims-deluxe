const fs=require('node:fs'),path=require('node:path'),http=require('node:http');
const puppeteer=require('puppeteer-core');
const root=path.resolve(__dirname,'..');
(async()=>{
 const {PGlite}=await import(path.join(root,'node_modules/@electric-sql/pglite/dist/index.js'));
 const db=new PGlite();
 await db.exec(`
  create role anon; create role authenticated;
  create schema auth; create schema crims_economy;
  create function auth.uid() returns uuid language sql as $$ select '00000000-0000-4000-8000-000000000242'::uuid $$;
  create table public.saves(user_id uuid, slot smallint, data text, day int, lv int, money float8, client_ver text, updated_at timestamptz default clock_timestamp(), primary key(user_id,slot));
  create table crims_economy.l231_config(id int primary key, mode text);
  insert into crims_economy.l231_config values (1,'enforce');
  create table crims_economy.l232_permits(user_id uuid, slot smallint, xid bigint, revision timestamptz, expected_data jsonb, primary key(user_id,slot,xid));
  create table crims_economy.l232_receipts(user_id uuid, slot smallint, request_id uuid, action text, at timestamptz default clock_timestamp(), args jsonb, before_state jsonb, after_state jsonb, outcome jsonb, revision timestamptz, primary key(user_id,request_id));
  create function crims_economy.safe_num(v text) returns numeric language plpgsql as $$ begin if v is null or v !~ '^[+-]?[0-9]+([.][0-9]+)?$' then return null; end if; return v::numeric; end $$;
  create function crims_economy.l236_n(v text, fallback numeric default 0) returns numeric language sql as $$ select coalesce(crims_economy.safe_num(v), fallback) $$;
  create function crims_economy.l236_int(v text, fallback integer default 0) returns integer language sql as $$ select case when crims_economy.safe_num(v) is null then fallback when crims_economy.safe_num(v)<>trunc(crims_economy.safe_num(v)) then null else crims_economy.safe_num(v)::int end $$;
  create function crims_economy.l236_total_xp(lv integer, xp numeric) returns numeric language sql as $$ select 50::numeric*(lv-1)*lv+xp $$;
  create function crims_economy.l236_xp_budget(elapsed interval) returns numeric language sql as $$ select 15000::numeric $$;
  create function crims_economy.l232_reset_at(u uuid) returns timestamptz language sql as $$ select '2020-01-01'::timestamptz $$;
  create function crims_economy.l232_random(n integer) returns integer language sql as $$ select 0 $$;
  create function crims_economy.l232_amount(p numeric, a numeric, b numeric) returns numeric language sql as $$ select greatest(a, least(b, p)) $$;
  create function crims_economy.l231_vector(p text) returns jsonb language sql as $$ select jsonb_build_object('money', (p::jsonb->>'money')::numeric, 'bank', coalesce((p::jsonb->>'bank')::numeric,0), 'fii', 0, 'cdb', 0, 'loan', 0, 'l214BankCarry', 0, 'ccu', 0) $$;
  create function crims_economy.l242_gate() returns trigger language plpgsql as $$
  begin
   delete from crims_economy.l232_permits p where p.user_id=new.user_id and p.slot=new.slot and p.xid=txid_current() and p.expected_data=new.data::jsonb;
   return new;
  end $$;
  create trigger saves_l242 before update on public.saves for each row execute function crims_economy.l242_gate();
  create function crims_economy.l232_cash(d jsonb, k text, delta numeric) returns jsonb language sql as $$ select jsonb_set(d, array[k], to_jsonb(coalesce((d->>k)::numeric,0)+delta), true) $$;
 `);
 for (const f of ['01_prepare242.sql','02_pay242.sql','05_fix242.sql','07_game_fixes242.sql']) await db.exec(fs.readFileSync(path.join(root,'dev/lote242',f),'utf8'));
 await db.exec(`update crims_economy.l242_config set enabled=true where id=1`);
 await db.exec(`insert into public.saves(user_id,slot,data,day,lv,money,client_ver) values ('00000000-0000-4000-8000-000000000242',1,'{"money":5000,"bank":0,"loan":0,"day":1,"lv":1,"xp":10,"pres":0,"ch":1,"res":0,"cdb":[],"fii":{"principal":0},"l82":{"cc":0,"ccu":"0"},"l39":{"ma":{"col":{}}},"w":[],"v":[],"last":1,"l214ver":242}',1,1,5000,'v242')`);
 const html=fs.readFileSync(path.join(root,'index.html'));
 const rpcErrors=[];
 const server=http.createServer(async (req,res)=>{
  if(req.method==='POST' && req.url.startsWith('/rpc/')){
   let body=''; for await (const c of req) body+=c;
   const b=JSON.parse(body||'{}');
   try{
    const q=req.url==='/rpc/l242_status'
     ? await db.query('select public.l242_status($1::smallint) as j',[b.p_slot||1])
     : req.url==='/rpc/l242_transact'
     ? await db.query('select public.l242_transact($1::smallint,$2::uuid,$3::timestamptz,$4,$5,$6) as j',[b.p_slot,b.p_request,b.p_revision,b.p_action,b.p_amount,b.p_item])
     : null;
    if(!q){ rpcErrors.push('rpc desconhecida '+req.url); res.writeHead(400,{'content-type':'application/json'}); res.end(JSON.stringify({message:'rpc desconhecida'})); return; }
    res.writeHead(200,{'content-type':'application/json'}); res.end(JSON.stringify(q.rows[0].j));
   }catch(e){ rpcErrors.push(String(e.message||e)); res.writeHead(400,{'content-type':'application/json'}); res.end(JSON.stringify({message:String(e.message||e)})); }
   return;
  }
  if(req.url==='/rev'){
   const q=await db.query('select updated_at from public.saves where slot=1');
   res.writeHead(200,{'content-type':'application/json'}); res.end(JSON.stringify({at:q.rows[0].updated_at}));
   return;
  }
  if(req.url==='/backdate'){
   const u=new URL(req.url,'http://127.0.0.1');
   await db.query(`update crims_economy.l242_play set started_at=clock_timestamp()-interval '30 seconds' where k=$1`,[u.searchParams.get('k')]);
   res.writeHead(200); res.end('ok');
   return;
  }
  res.writeHead(200,{'content-type':'text/html; charset=utf-8'}); res.end(html);
 });
 await new Promise(r=>server.listen(0,'127.0.0.1',r));
 const port=server.address().port;
 const browser=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',headless:'new',args:['--no-sandbox','--disable-gpu']});
 const page=await browser.newPage();
 const pageErrors=[];
 page.on('pageerror',e=>pageErrors.push(String(e.message||e)));
 await page.goto('http://127.0.0.1:'+port+'/',{waitUntil:'domcontentloaded',timeout:60000});
 await page.waitForFunction(()=>typeof l242Run==='function',{timeout:30000});
 const notes=await page.evaluate(async (port)=>{
  window.l43Sess=()=>({uid:'p',at:'t'});
  window.l43Tok=async()=>({uid:'p',at:'t'});
  window.l207SameSession=()=>true;
  window.l43Up=async()=>true;
  window.l43Meta=()=>({at:window.__rev});
  window.l43Fetch=async (url,opt)=>{
   const raw=String(url);
   if(!raw.includes('l242_status')&&!raw.includes('l242_transact')) return {};
   const name=raw.includes('l242_status')?'l242_status':'l242_transact';
   const res=await fetch('http://127.0.0.1:'+port+'/rpc/'+name,{method:'POST',body:JSON.stringify((opt&&opt.b)||{})});
   const j=await res.json();
   if(!res.ok) throw new Error(j.message||'rpc');
   if(j.revision) window.__rev=j.revision;
   return j;
  };
  window.__rev=(await (await fetch('http://127.0.0.1:'+port+'/rev')).json()).at;
  L242.q=await l242Refresh();
  S.money=5000; S.lv=1;
  const before=Number(S.money);
  let why=''; const ot=toast; toast=m=>{why=String(m)};
  const chest=await l242Run('l242_chest','chest');
  toast=ot;
  if(!chest||!(Number(S.money)>before)) throw new Error('bau '+JSON.stringify(chest)+' money '+S.money+' why '+why);
  if(Number(chest.money)!==300) throw new Error('bau mostrou '+chest.money);
  const notes=['chest '+S.money+' '+(chest.cards||[])[0]];
  async function play(kind){
   const b=Number(S.money);
   if(!await l242Start(kind)) throw new Error(kind+' start '+why);
   await fetch('http://127.0.0.1:'+port+'/backdate?k='+encodeURIComponent(kind));
   const out=await l242Finish(kind, kind==='rpg'?'1':kind, 1);
   if(!out||!(Number(S.money)>b)) throw new Error(kind+' '+JSON.stringify(out)+' '+S.money+' '+why);
   notes.push(kind+' '+out.money+' '+S.money);
  }
  await play('pesca');
  await play('rpg');
  await play('bball');
  await play('fight');
  await play('map');
  save();
  return notes;
 }, port);
 if(rpcErrors.length) throw new Error('RPC errors: '+rpcErrors.join(' | '));
 if(pageErrors.length) throw new Error('page errors: '+pageErrors.join(' | '));
 console.log('PASS browser', JSON.stringify(notes));
 await browser.close(); server.close(); await db.close();
})().catch(e=>{console.error(e); process.exit(1)});
