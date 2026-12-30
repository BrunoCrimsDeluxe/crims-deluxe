-- Competitions: server-only score and timing; no local "win", "draw", or amount input.
create table crims_economy.l245_tournament(
 user_id uuid not null, slot smallint not null,epoch timestamptz not null,
 kind text not null check(kind in('league','race','rel','nac','est','taca','wc')),
 id uuid not null unique,fee numeric not null,rounds int not null,
 round int not null default 0,wins int not null default 0,points int not null default 0,
 returned numeric not null default 0,done boolean not null default false,
 next_at timestamptz not null,opened_at timestamptz not null,
 last jsonb, standings int[] not null default array[0,0,0,0,0,0],primary key(user_id,slot,kind),check(fee>0 and returned>=0 and returned<=fee and round between 0 and rounds)
);
create table crims_economy.l245_patrol(
 user_id uuid not null,slot smallint not null,epoch timestamptz not null,id uuid not null unique,
 theft int not null check(theft between 0 and 100),illegal int not null check(illegal between 0 and 100),
 opened_at timestamptz not null,done boolean not null default false,last jsonb,primary key(user_id,slot)
);
create table crims_economy.l245_usage(
 user_id uuid not null,slot smallint not null,epoch timestamptz not null,k text not null,at timestamptz not null,
 day date not null,n int not null default 0,primary key(user_id,slot,k)
);
create table crims_economy.l245_stage(
 user_id uuid not null,slot smallint not null,epoch timestamptz not null,id uuid not null unique,
 ready_at timestamptz not null,done boolean not null default false,primary key(user_id,slot)
);
alter table crims_economy.l245_tournament enable row level security;
alter table crims_economy.l245_patrol enable row level security;
alter table crims_economy.l245_usage enable row level security;
alter table crims_economy.l245_stage enable row level security;
revoke all on crims_economy.l245_tournament,crims_economy.l245_patrol,crims_economy.l245_usage,crims_economy.l245_stage from public,anon,authenticated;

create function crims_economy.l245_limit(u uuid,sl smallint,e timestamptz,k0 text,n0 timestamptz,delay_seconds int,day_max int)
returns void language plpgsql set search_path='' as $$
declare v crims_economy.l245_usage%rowtype;dy date:=(n0 at time zone 'utc')::date;
begin
 select * into v from crims_economy.l245_usage where user_id=u and slot=sl and k=k0 for update;
 if v.epoch=e then
  if v.at+make_interval(secs=>delay_seconds)>n0 then raise exception 'CD3_L232_COOLDOWN';end if;
  if v.day=dy and v.n>=day_max then raise exception 'CD3_L238_CAP';end if;
 end if;
 insert into crims_economy.l245_usage(user_id,slot,epoch,k,at,day,n) values(u,sl,e,k0,n0,dy,1)
 on conflict(user_id,slot,k) do update set epoch=e,at=n0,day=dy,n=case when l245_usage.day=dy and l245_usage.epoch=e then l245_usage.n+1 else 1 end;
end $$;

create function crims_economy.l245_score(u uuid) returns jsonb language plpgsql volatile set search_path='' as $$
declare x int:=0;y int:=0;rating int:=crims_economy.l241_club_strength(u);opponent int:=55+crims_economy.l232_random(21);i int;
begin
 -- 5 scoring opportunities per club; rating is derived from verified purchases.
 for i in 1..5 loop
  if crims_economy.l232_random(100)<greatest(8,least(45,24+(rating-opponent)/2)) then x:=x+1;end if;
  if crims_economy.l232_random(100)<greatest(8,least(45,24+(opponent-rating)/2)) then y:=y+1;end if;
 end loop;
 return jsonb_build_object('x',x,'y',y,'result',case when x>y then 'win' when x=y then 'draw' else 'loss' end,'rating',rating,'opponent',opponent);
end $$;

create function crims_economy.l245_gain(d jsonb,n int) returns jsonb language plpgsql immutable set search_path='' as $$
declare lv int:=greatest(1,coalesce((d->>'lv')::int,1));xp numeric:=greatest(0,coalesce(crims_economy.safe_num(d->>'xp'),0))+n;r numeric:=coalesce(crims_economy.safe_num(d->>'res'),0);
begin
 while xp>=lv*100 loop xp:=xp-lv*100;lv:=lv+1;r:=r+10;end loop;
 return d||jsonb_build_object('lv',lv,'xp',xp,'res',r);
end $$;

-- Server catalogue of frequent costs; no caller-supplied price or currency.
create function crims_economy.l245_service(d jsonb,k text) returns jsonb language plpgsql set search_path='' as $$
declare cost numeric;v numeric;en numeric:=coalesce(crims_economy.safe_num(d->>'en'),0);hp numeric:=coalesce(crims_economy.safe_num(d->>'hp'),0);lv int;needed int:=0;xp int:=0;f int;r jsonb;g jsonb;l7 jsonb;
begin
 if k is null then raise exception 'CD3_L233_ITEM';end if;
 if k in('plan','stamina','box','bag','bail') then raise exception 'CD3_L245_UNPROVEN';end if;
 case k
 when 'food0' then cost:=50;d:=d||jsonb_build_object('hu',least(100,coalesce(crims_economy.safe_num(d->>'hu'),0)+30));
 when 'food1' then cost:=20;d:=d||jsonb_build_object('th',least(100,coalesce(crims_economy.safe_num(d->>'th'),0)+30));
 when 'food2' then cost:=100;d:=d||jsonb_build_object('en',least(100,en+10));
 when 'heal' then cost:=1000;d:=d||jsonb_build_object('hp',least(100,hp+50));
 when 'sleep' then
  if coalesce(crims_economy.safe_num(d->>'jail'),0)>0 or coalesce(crims_economy.safe_num(d->>'hosp'),0)>0 then raise exception 'CD3_L245_UNAVAILABLE';end if;
  cost:=1000;l7:=coalesce(d->'l7','{}');l7:=l7||jsonb_build_object('stress',greatest(0,coalesce(crims_economy.safe_num(l7->>'stress'),0)-15),'last',coalesce(l7->'last','{}')||jsonb_build_object('sleep',coalesce((d->>'day')::int,1)+1));
  d:=d||jsonb_build_object('day',coalesce((d->>'day')::int,1)+1,'en',least(100,en+40),'hp',least(100,hp+15),'l7',l7,'tn',0);
 when 'heatkit' then cost:=18000;d:=d||jsonb_build_object('heatKits',greatest(0,coalesce((d->>'heatKits')::int,0))+1);
 when 'plan' then cost:=50000;d:=d||jsonb_build_object('gm',greatest(0,coalesce((d->>'gm')::int,0))+5);
 when 'gymxp' then cost:=1000;needed:=10;xp:=50;
 when 'gym0' then cost:=200;needed:=10;xp:=5;f:=3;
 when 'gym1' then cost:=800;needed:=25;xp:=13;f:=10;
 when 'gym2' then cost:=3000;needed:=15;xp:=8;f:=18;
 when 'stamina' then
  lv:=greatest(0,coalesce((d->>'staminaLevel')::int,0));if lv>=20 or coalesce(crims_economy.safe_num(d->>'stamina'),0)<10 then raise exception 'CD3_L245_UNAVAILABLE';end if;
  cost:=4500+650*lv;needed:=15;xp:=10;d:=d||jsonb_build_object('staminaLevel',lv+1,'stamina',greatest(0,least(100+(lv+1)*5,coalesce(crims_economy.safe_num(d->>'stamina'),0)-5)));
 when 'box' then
  r:=coalesce(d->'l17','{}');g:=coalesce(r->'gym','{}');lv:=greatest(0,coalesce((g->>'box')::int,0));if lv>=20 then raise exception 'CD3_L245_UNAVAILABLE';end if;
  cost:=round(6000*(1+lv*.35));needed:=20;xp:=20;d:=d||jsonb_build_object('l17',r||jsonb_build_object('gym',g||jsonb_build_object('box',lv+1)));
 when 'bag' then
  r:=coalesce(d->'rpg','{}');lv:=greatest(0,coalesce((r->>'bagX')::int,0));if lv>=7 then raise exception 'CD3_L245_UNAVAILABLE';end if;cost:=5000*power(2,lv);d:=d||jsonb_build_object('rpg',r||jsonb_build_object('bagX',lv+1));
 when 'bail' then
  v:=coalesce(crims_economy.safe_num(d->>'jail'),0);if v<=0 then raise exception 'CD3_L245_UNAVAILABLE';end if;cost:=ceil(v)*60;d:=d||jsonb_build_object('jail',0,'heat',coalesce(crims_economy.safe_num(d->>'heat'),0)*.7);
 when 'fight' then
  if coalesce(crims_economy.safe_num(d->>'stamina'),0)<25 then raise exception 'CD3_L245_UNAVAILABLE';end if;cost:=10000;needed:=20;
  d:=d||jsonb_build_object('stamina',coalesce(crims_economy.safe_num(d->>'stamina'),0)-25);
  if crims_economy.l232_random(100)<42 then d:=d||jsonb_build_object('res',coalesce(crims_economy.safe_num(d->>'res'),0)+12);else d:=d||jsonb_build_object('hp',greatest(1,hp-15-crims_economy.l232_random(16)));end if;
 else raise exception 'CD3_L233_ITEM';
 end case;
 if needed>0 then if en<needed then raise exception 'CD3_L245_UNAVAILABLE';end if;d:=d||jsonb_build_object('en',en-needed);end if;
 if f is not null then
  d:=d||jsonb_build_object('fp',coalesce(crims_economy.safe_num(d->>'fp'),0)+f,'hu',greatest(0,coalesce(crims_economy.safe_num(d->>'hu'),0)-3),'th',greatest(0,coalesce(crims_economy.safe_num(d->>'th'),0)-4));
 end if;
 if xp>0 then d:=crims_economy.l245_gain(d,xp);end if;
 d:=crims_economy.l243_cash(d,'money',-cost);
 return jsonb_build_object('data',d,'cost',cost,'service',k);
end $$;

-- Questões do jogo existente: chaves privadas; só a questão atual é retornada.
create table crims_economy.l245_exam(
 user_id uuid not null,slot smallint not null,epoch timestamptz not null,id uuid not null unique,
 exam_day date not null,seq int not null default 0,right1 int not null default 0,right2 int not null default 0,
 questions jsonb not null,result text,primary key(user_id,slot)
);
alter table crims_economy.l245_exam enable row level security;
revoke all on crims_economy.l245_exam from public,anon,authenticated;
create function crims_economy.l245_exam_deal() returns jsonb language plpgsql volatile set search_path='' as $$
declare q1 jsonb:=$q1$[["Qual é a lei máxima do Brasil?", "Constituição Federal", "Código Penal", "CLT", "Código Civil"], ["O habeas corpus protege qual direito?", "Liberdade de ir e vir", "Direito de propriedade", "Direito ao voto", "Direito à imagem"], ["Em que ano foi promulgada a Constituição atual?", "1988", "1967", "1946", "2002"], ["Quem julga os crimes dolosos contra a vida?", "Tribunal do Júri", "Juiz do Trabalho", "Delegado de polícia", "Tribunal de Contas"], ["Qual tribunal é o guardião da Constituição?", "STF", "TST", "TSE", "Tribunal de Contas"], ["Qual é a maioridade penal no Brasil?", "18 anos", "16 anos", "21 anos", "14 anos"], ["Qual código trata de contratos, família e herança?", "Código Civil", "Código Penal", "Código Eleitoral", "Código de Trânsito"], ["Os direitos do trabalhador com carteira estão principalmente na:", "CLT", "Lei de Licitações", "Lei do Inquilinato", "Código Florestal"], ["A presunção de inocência quer dizer que:", "Ninguém é culpado até a condenação definitiva", "Todo preso é culpado", "O juiz decide sem provas", "A polícia condena"], ["Quem normalmente propõe a ação penal pública?", "Ministério Público", "A vítima sempre", "O delegado", "O juiz"], ["O recurso contra a sentença no processo civil chama-se:", "Apelação", "Embargos de gaveta", "Habeas data", "Petição inicial"], ["Contra ato ilegal de autoridade que fere direito líquido e certo (que não seja liberdade de locomoção) cabe:", "Mandado de segurança", "Habeas corpus", "Ação de despejo", "Usucapião"], ["O Código de Defesa do Consumidor protege:", "Quem compra produtos e serviços", "Só empresas", "Só o governo", "Só bancos"], ["Quem regula e fiscaliza a advocacia no Brasil?", "A OAB", "O Detran", "A Receita Federal", "O Ibama"], ["O que diferencia o roubo do furto?", "Violência ou grave ameaça", "O valor do objeto", "O horário", "O lugar"], ["Quem julga o Presidente da República por crime de responsabilidade?", "Senado Federal", "Câmara Municipal", "STJ", "Tribunal do Júri"], ["Idade mínima para ser candidato a Presidente:", "35 anos", "18 anos", "25 anos", "40 anos"], ["Lavagem de dinheiro é:", "Esconder a origem ilegal de bens e valores", "Pagar impostos atrasados", "Abrir conta no banco", "Trocar moeda estrangeira"], ["A fiança serve para:", "Responder ao processo em liberdade", "Comprar a absolvição", "Pagar o advogado", "Encerrar o processo"], ["Prisão em flagrante deve ser comunicada ao juiz em até:", "24 horas", "30 dias", "1 semana", "1 ano"], ["O advogado é indispensável à administração da justiça segundo:", "A Constituição Federal", "O Código de Trânsito", "A CLT", "O Estatuto do Torcedor"], ["Usucapião é:", "Adquirir um bem pela posse prolongada", "Um tipo de imposto", "Um recurso penal", "Uma multa de trânsito"], ["Quem paga as custas quando perde a ação, em regra?", "A parte vencida", "O juiz", "O cartório", "Ninguém"], ["O Tribunal Superior Eleitoral cuida de:", "Eleições", "Crimes militares", "Contratos", "Impostos"]]$q1$;q2 jsonb:=$q2$[["Seu cliente foi preso sem flagrante e sem ordem de um juiz.", "Habeas corpus"], ["Seu cliente perdeu a ação na 1ª instância e quer recorrer.", "Apelação"], ["A prefeitura negou um alvará contra o que diz a lei, ferindo direito líquido e certo.", "Mandado de segurança"], ["Seu cliente foi processado numa ação cível e precisa se defender.", "Contestação"], ["Empregado demitido não recebeu as verbas da rescisão.", "Reclamação trabalhista"], ["Um devedor não pagou o valor de um contrato assinado.", "Ação de cobrança"], ["Seu cliente precisa sair da prisão preventiva pagando um valor ao Estado.", "Pedido de liberdade com fiança"], ["O inquilino parou de pagar o aluguel há meses.", "Ação de despejo"]]$q2$;q jsonb;options jsonb;ans text;outq jsonb:='[]';i int;opts jsonb;
begin
 for q in select value from jsonb_array_elements(q1) order by random() limit 10 loop
  ans:=q->>1;select jsonb_agg(x order by random()) into options from jsonb_array_elements(q-0)x;
  outq:=outq||jsonb_build_array(jsonb_build_object('question',q->>0,'options',options,'answer',ans));
 end loop;
 for q in select value from jsonb_array_elements(q2) order by random() limit 4 loop
  ans:=q->>1;select jsonb_agg(z order by random()) into options from (select to_jsonb(ans) z union all select z from (select x->1 z from jsonb_array_elements(q2)x where x->>1<>ans order by random() limit 3)t) c;
  outq:=outq||jsonb_build_array(jsonb_build_object('question',q->>0,'options',options,'answer',ans));
 end loop;
 return outq;
end $$;
create function crims_economy.l245_exam_view(h crims_economy.l245_exam) returns jsonb language sql immutable set search_path='' as $$
 select case when h.id is null then null else jsonb_build_object('id',h.id,'seq',h.seq,'right1',h.right1,'right2',h.right2,'result',h.result,'day',h.exam_day,'question',case when h.result is null then (h.questions->h.seq)-'answer' else null end) end
$$;

create function crims_economy.l245_apply(p_slot smallint,p_request uuid,p_revision timestamptz,p_action text,p_amount numeric,p_item text)
returns jsonb language plpgsql set search_path='' as $$
declare u uuid:=auth.uid();e timestamptz;n timestamptz:=clock_timestamp();dy date:=(n at time zone 'utc')::date;
 s public.saves%rowtype;oldrec crims_economy.l232_receipts%rowtype;before_v jsonb;d jsonb;args jsonb:=jsonb_build_object('amount',p_amount,'item',p_item);outc jsonb;
 tr crims_economy.l245_tournament%rowtype;pa crims_economy.l245_patrol%rowtype;st crims_economy.l245_stage%rowtype;ex crims_economy.l245_exam%rowtype;offi crims_economy.l240_office%rowtype;
 k text;eid uuid;v numeric:=0;cost numeric:=0;fee numeric;rounds0 int;score jsonb;result0 text;seq0 int;ans int;correct boolean;bad boolean;arr int[];pts int[]:=array[25,18,15,12,10,8];i int;j int;tmp int;place int;champ boolean:=false;v_exists boolean;
begin
 if u is null then raise exception 'CD3_L232_LOGIN' using errcode='42501';end if;
 if p_slot is null or p_slot not between 1 and 3 or p_request is null or p_revision is null or p_amount is not null or length(coalesce(p_item,''))>128 then raise exception 'CD3_L232_REQUEST';end if;
 if not exists(select 1 from crims_economy.l231_config where mode='enforce') or not exists(select 1 from crims_economy.l232_config where enabled) then raise exception 'CD3_L232_MAINTENANCE';end if;
 perform pg_advisory_xact_lock(hashtextextended('l232:'||u::text,0));
 select * into s from public.saves where user_id=u and slot=p_slot for update;
 if not found then raise exception 'CD3_L232_NO_SAVE';end if;
 select * into oldrec from crims_economy.l232_receipts where user_id=u and request_id=p_request;
 if found then
  if oldrec.slot<>p_slot or oldrec.action<>p_action or oldrec.args<>args then raise exception 'CD3_L232_REQUEST_REUSE';end if;
  return jsonb_build_object('duplicate',true,'revision',s.updated_at,'receipt_revision',oldrec.revision,'outcome',oldrec.outcome,'data',s.data);
 end if;
 if s.updated_at is distinct from p_revision then raise exception 'CD3_L232_REVISION' using errcode='40001';end if;
 e:=crims_economy.l232_reset_at(u);before_v:=crims_economy.l231_vector(s.data);if before_v is null then raise exception 'CD3_L232_INVALID_SAVE';end if;
 d:=s.data::jsonb-'l224journal';
 if p_action='l245_service' then
  perform crims_economy.l245_limit(u,p_slot,e,'service:'||p_item,n,case when p_item='sleep' then 8 else 0 end,case when p_item='sleep' then 10 else 1000 end);
  outc:=crims_economy.l245_service(d,p_item);d:=outc->'data';outc:=outc-'data';
 elsif p_action='l245_match' then
  if p_item is not null then raise exception 'CD3_L232_REQUEST';end if;
  perform crims_economy.l245_limit(u,p_slot,e,'match',n,20,100);
  perform crims_economy.l238_take(u,e,'club_match',false);
  score:=crims_economy.l245_score(u);
  v:=case score->>'result' when 'win' then 1500+crims_economy.l232_random(2001) when 'draw' then 500+crims_economy.l232_random(501) else 0 end;
  d:=crims_economy.l243_cash(d,'money',v);outc:=score||jsonb_build_object('prize',v);
 elsif p_action='l245_tour_enter' then
  k:=p_item;
  fee:=case k when 'league' then 20000 when 'race' then 75000 when 'rel' then 3000 when 'nac' then 10000 when 'est' then 40000 when 'taca' then 100000 when 'wc' then 250000 else null end;
  if fee is null then raise exception 'CD3_L233_ITEM';end if;
  rounds0:=case k when 'league' then 18 when 'race' then 6 when 'rel' then 1 when 'nac' then 3 when 'est' then 3 when 'taca' then 4 else 5 end;
  if exists(select 1 from crims_economy.l245_tournament where user_id=u and slot=p_slot and epoch=e and kind=k and not done) then raise exception 'CD3_L245_OPEN';end if;
  perform crims_economy.l245_limit(u,p_slot,e,'enter:'||k,n,60,4);
  d:=crims_economy.l243_cash(d,'money',-fee);
  insert into crims_economy.l245_tournament(user_id,slot,epoch,kind,id,fee,rounds,next_at,opened_at) values(u,p_slot,e,k,gen_random_uuid(),fee,rounds0,n+interval '10 seconds',n)
  on conflict(user_id,slot,kind) do update set epoch=e,id=excluded.id,fee=excluded.fee,rounds=excluded.rounds,round=0,wins=0,points=0,returned=0,done=false,next_at=excluded.next_at,opened_at=n,last=null,standings=array[0,0,0,0,0,0] returning * into tr;
  outc:=jsonb_build_object('tournament',to_jsonb(tr)-array['user_id','epoch','slot']);
 elsif p_action in ('l245_tour_play','l245_tour_close') then
  begin eid:=p_item::uuid;exception when others then raise exception 'CD3_L233_ITEM';end;
  select * into tr from crims_economy.l245_tournament where user_id=u and slot=p_slot and epoch=e and id=eid and not done for update;
  if not found then raise exception 'CD3_L233_NOT_READY';end if;
  if p_action='l245_tour_close' then
   if tr.round=0 then v:=tr.fee-tr.returned;end if;
   tr.returned:=tr.returned+v;tr.done:=true;score:=jsonb_build_object('closed',true,'refund',v);
  else
   if n<tr.next_at then raise exception 'CD3_L232_COOLDOWN';end if;
   tr.round:=tr.round+1;
   if tr.kind='race' then
    arr:=array[1,2,3,4,5,6];for i in reverse 6..2 loop j:=1+crims_economy.l232_random(i);tmp:=arr[i];arr[i]:=arr[j];arr[j]:=tmp;end loop;
    for i in 1..6 loop tr.standings[arr[i]]:=tr.standings[arr[i]]+pts[i];if arr[i]=1 then place:=i;end if;end loop;
    tr.points:=tr.standings[1];if place=1 then tr.wins:=tr.wins+1;end if;
    tr.done:=tr.round>=tr.rounds;
    champ:=tr.done and tr.standings[1]>(select max(z) from unnest(tr.standings[2:6])z);
    if champ then v:=tr.fee;end if;
    score:=jsonb_build_object('place',place,'order',arr,'champion',champ,'result',case when place=1 then 'win' else 'loss' end);
   else
    score:=crims_economy.l245_score(u);result0:=score->>'result';
    if tr.kind<>'league' and result0='draw' then
     result0:=case when crims_economy.l232_random(2)=0 then 'win' else 'loss' end;score:=score||jsonb_build_object('result',result0,'penalties',true);
    end if;
    if result0='win' then tr.wins:=tr.wins+1;tr.points:=tr.points+3;elsif result0='draw' then tr.points:=tr.points+1;end if;
    if tr.kind='league' then
     v:=case result0 when 'win' then 1200 when 'draw' then 400 else 0 end;tr.done:=tr.round>=tr.rounds;
    else tr.done:=result0<>'win' or tr.round>=tr.rounds;champ:=tr.done and result0='win' and tr.round>=tr.rounds;if champ then v:=tr.fee;end if;end if;
    score:=score||jsonb_build_object('champion',champ);
   end if;
   v:=least(v,greatest(0,tr.fee-tr.returned));v:=crims_economy.l240_collect(u,v);
   tr.returned:=tr.returned+v;tr.next_at:=n+interval '20 seconds';
   score:=score||jsonb_build_object('prize',v);
  end if;
  d:=crims_economy.l243_cash(d,'money',v);
  tr.last:=score;update crims_economy.l245_tournament set round=tr.round,wins=tr.wins,points=tr.points,returned=tr.returned,done=tr.done,next_at=tr.next_at,last=tr.last,standings=tr.standings where id=tr.id;
  outc:=jsonb_build_object('tournament',to_jsonb(tr)-array['user_id','epoch','slot'],'money',v);
 elsif p_action='l245_patrol_start' then
  if p_item is not null then raise exception 'CD3_L232_REQUEST';end if;
  if exists(select 1 from crims_economy.l245_patrol where user_id=u and slot=p_slot and epoch=e and not done) then raise exception 'CD3_L245_OPEN';end if;
  perform crims_economy.l245_limit(u,p_slot,e,'patrol',n,60,100);
  insert into crims_economy.l245_patrol(user_id,slot,epoch,id,theft,illegal,opened_at) values(u,p_slot,e,gen_random_uuid(),crims_economy.l232_random(101),crims_economy.l232_random(101),n)
  on conflict(user_id,slot) do update set epoch=e,id=excluded.id,theft=excluded.theft,illegal=excluded.illegal,opened_at=n,done=false,last=null returning * into pa;
  outc:=jsonb_build_object('patrol',to_jsonb(pa)-array['user_id','epoch','slot']);
 elsif p_action='l245_patrol_decide' then
  k:=split_part(coalesce(p_item,''),'|',2);if k not in('arrest','release') then raise exception 'CD3_L233_ITEM';end if;
  begin eid:=split_part(p_item,'|',1)::uuid;exception when others then raise exception 'CD3_L233_ITEM';end;
  select * into pa from crims_economy.l245_patrol where user_id=u and slot=p_slot and epoch=e and id=eid and not done for update;
  if not found then raise exception 'CD3_L233_NOT_READY';end if;
  if n<pa.opened_at+interval '5 seconds' then raise exception 'CD3_L232_COOLDOWN';end if;
  bad:=pa.theft>=60 or pa.illegal>=60;
  if k='arrest' and bad then v:=crims_economy.l240_collect(u,crims_economy.l240_mint(u,e,p_slot,dy,500));
  elsif k='arrest' and not bad then v:=-least(500,(before_v->>'money')::numeric);end if;
  d:=crims_economy.l243_cash(d,'money',v);pa.done:=true;pa.last:=jsonb_build_object('action',k,'illegal_indicator',bad,'money',v);
  update crims_economy.l245_patrol set done=true,last=pa.last where id=pa.id;
  outc:=jsonb_build_object('patrol',to_jsonb(pa)-array['user_id','epoch','slot'],'money',v);
 elsif p_action='l245_tut' then
  k:=p_item;
  if k='wk' or k='job' then v_exists:=exists(select 1 from crims_economy.l232_receipts where user_id=u and action='l233_job_claim' and at>=e);
  elsif k='cr' then v_exists:=exists(select 1 from crims_economy.l232_receipts where user_id=u and action='l238_crime' and outcome->>'ok'='true' and at>=e);
  elsif k='biz' then v_exists:=exists(select 1 from crims_economy.l233_asset where user_id=u and epoch=e and level>0);
  elsif k='gym' then v_exists:=exists(select 1 from crims_economy.l232_receipts where user_id=u and action='l245_service' and outcome->>'service' in('gym0','gym1','gym2','gymxp','box','stamina') and at>=e);
  else v_exists:=false;end if;
  if not v_exists then raise exception 'CD3_L245_UNPROVEN';end if;
  if exists(select 1 from crims_economy.l238_once o where o.user_id=u and o.epoch=e and o.kind='tut' and o.k=p_item) then raise exception 'CD3_L233_NOT_READY';end if;
  v:=case k when 'wk' then 200 when 'cr' then 300 when 'biz' then 400 else 300 end;
  if coalesce((select sum(paid) from crims_economy.l238_once where user_id=u and epoch=e and kind='tut'),0)+v>3000 then raise exception 'CD3_L238_CAP';end if;
  insert into crims_economy.l238_once(user_id,epoch,kind,k,paid) values(u,e,'tut',k,v);
  d:=crims_economy.l243_cash(d,'money',v);outc:=jsonb_build_object('tut',k,'money',v);
 elsif p_action='l245_stage_start' then
  if p_item is not null then raise exception 'CD3_L232_REQUEST';end if;
  if exists(select 1 from crims_economy.l245_stage where user_id=u and slot=p_slot and epoch=e and not done) then raise exception 'CD3_L245_OPEN';end if;
  perform crims_economy.l238_take(u,e,'guitar',true);perform crims_economy.l238_take(u,e,'guitar',false);
  perform crims_economy.l245_limit(u,p_slot,e,'stage',n,10,30);
  insert into crims_economy.l245_stage values(u,p_slot,e,gen_random_uuid(),n+interval '10 seconds',false)
  on conflict(user_id,slot) do update set epoch=e,id=excluded.id,ready_at=excluded.ready_at,done=false returning * into st;
  outc:=jsonb_build_object('stage',to_jsonb(st)-array['user_id','epoch','slot']);
 elsif p_action='l245_stage_claim' then
  begin eid:=p_item::uuid;exception when others then raise exception 'CD3_L233_ITEM';end;
  select * into st from crims_economy.l245_stage where user_id=u and slot=p_slot and epoch=e and id=eid and not done for update;
  if not found or st.ready_at>n then raise exception 'CD3_L233_NOT_READY';end if;
  v:=500; -- Same fixed confirmed amount as L241; no client diploma/title.
  if coalesce((select sum(o.paid) from crims_economy.l238_once o where o.user_id=u and o.epoch=e and o.kind='guitar' and (o.at at time zone 'utc')::date=dy),0)+v>coalesce((select guitar_cap from crims_economy.l241_config where id=1),15000) then raise exception 'CD3_L238_CAP';end if;
  insert into crims_economy.l238_once(user_id,epoch,kind,k,paid) values(u,e,'guitar',st.id::text,v);
  update crims_economy.l245_stage set done=true where id=st.id;
  d:=crims_economy.l243_cash(d,'money',v);outc:=jsonb_build_object('money',v);
 elsif p_action='l245_exam_start' then
  if p_item is not null then raise exception 'CD3_L232_REQUEST';end if;
  if exists(select 1 from crims_economy.l245_exam where user_id=u and slot=p_slot and epoch=e and (exam_day=dy or result is null or result='pass')) then raise exception 'CD3_L245_OPEN';end if;
  d:=crims_economy.l243_cash(d,'money',-5000);
  insert into crims_economy.l245_exam(user_id,slot,epoch,id,exam_day,questions) values(u,p_slot,e,gen_random_uuid(),dy,crims_economy.l245_exam_deal())
  on conflict(user_id,slot) do update set epoch=e,id=excluded.id,exam_day=dy,questions=excluded.questions,seq=0,right1=0,right2=0,result=null returning * into ex;
  outc:=jsonb_build_object('exam',crims_economy.l245_exam_view(ex),'fee',5000);
 elsif p_action='l245_exam_answer' then
  begin eid:=split_part(p_item,'|',1)::uuid;seq0:=split_part(p_item,'|',2)::int;ans:=split_part(p_item,'|',3)::int;exception when others then raise exception 'CD3_L233_ITEM';end;
  select * into ex from crims_economy.l245_exam where user_id=u and slot=p_slot and epoch=e and id=eid and result is null for update;
  if not found or seq0<>ex.seq or ans not between 0 and 3 then raise exception 'CD3_L233_NOT_READY';end if;
  correct:=(ex.questions->ex.seq->'options'->>ans)=(ex.questions->ex.seq->>'answer');if correct is null then raise exception 'CD3_L233_ITEM';end if;
  if correct then if ex.seq<10 then ex.right1:=ex.right1+1;else ex.right2:=ex.right2+1;end if;end if;
  ex.seq:=ex.seq+1;if ex.seq=10 and ex.right1<6 then ex.result:='fail1';elsif ex.seq=14 then ex.result:=case when ex.right2>=3 then 'pass' else 'fail2' end;end if;
  update crims_economy.l245_exam set seq=ex.seq,right1=ex.right1,right2=ex.right2,result=ex.result where id=ex.id;
  if ex.result='pass' then
   insert into crims_economy.l240_office(user_id,epoch,slot,lv,exam_ok,exam_open) values(u,e,p_slot,0,true,false) on conflict(user_id,epoch,slot) do update set exam_ok=true,exam_open=false;
   d:=d||jsonb_build_object('l240cart',true);
  end if;
  outc:=jsonb_build_object('exam',crims_economy.l245_exam_view(ex),'correct',correct);
 elsif p_action='l245_office_new' then
  if not exists(select 1 from crims_economy.l245_exam where user_id=u and slot=p_slot and epoch=e and result='pass') then raise exception 'CD3_L245_UNPROVEN';end if;
  if exists(select 1 from crims_economy.l240_office where user_id=u and epoch=e and slot=p_slot and lv>0) then raise exception 'CD3_L245_OPEN';end if;
  d:=crims_economy.l243_cash(d,'money',-3000000);update crims_economy.l240_office set lv=1 where user_id=u and epoch=e and slot=p_slot;
  outc:=jsonb_build_object('cost',3000000,'lv',1);
 elsif p_action='l245_office_day' then
  if not exists(select 1 from crims_economy.l245_exam where user_id=u and slot=p_slot and epoch=e and result='pass') then raise exception 'CD3_L245_UNPROVEN';end if;
  select * into offi from crims_economy.l240_office where user_id=u and epoch=e and slot=p_slot and lv>0 for update;
  if not found or offi.day_paid=dy then raise exception 'CD3_L233_NOT_READY';end if;
  v:=crims_economy.l240_collect(u,crims_economy.l240_mint(u,e,p_slot,dy,8000));d:=crims_economy.l243_cash(d,'money',v);
  update crims_economy.l240_office set day_paid=dy where user_id=u and epoch=e and slot=p_slot;
  outc:=jsonb_build_object('income',v,'net',v,'salary',0);
 else raise exception 'CD3_L232_ACTION';end if;
 return crims_economy.l238_commit(p_slot,p_request,s,d,before_v,p_action,args,outc);
end $$;

create function public.economy_official_state(p_slot smallint) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare u uuid:=auth.uid();e timestamptz;pa crims_economy.l245_patrol%rowtype;st crims_economy.l245_stage%rowtype;ex crims_economy.l245_exam%rowtype;ofi crims_economy.l240_office%rowtype;
begin
 if u is null then raise exception 'CD3_L232_LOGIN' using errcode='42501';end if;
 if p_slot is null or p_slot not between 1 and 3 then raise exception 'CD3_L232_REQUEST';end if;
 e:=crims_economy.l232_reset_at(u);
 select * into pa from crims_economy.l245_patrol where user_id=u and slot=p_slot and epoch=e;
 select * into st from crims_economy.l245_stage where user_id=u and slot=p_slot and epoch=e;
 select * into ex from crims_economy.l245_exam where user_id=u and slot=p_slot and epoch=e;
 select * into ofi from crims_economy.l240_office where user_id=u and slot=p_slot and epoch=e;
 return jsonb_build_object('strict',true,'server_time',now(),
 'tournaments',coalesce((select jsonb_agg(to_jsonb(t)-array['user_id','epoch','slot'] order by t.kind) from crims_economy.l245_tournament t where t.user_id=u and t.slot=p_slot and t.epoch=e),'[]'::jsonb),
 'patrol',case when pa.id is not null then to_jsonb(pa)-array['user_id','epoch','slot'] else null end,
 'stage',case when st.id is not null and not st.done then to_jsonb(st)-array['user_id','epoch','slot'] else null end,
 'exam',crims_economy.l245_exam_view(ex),'office',case when ofi.user_id is not null then jsonb_build_object('lv',ofi.lv,'day_paid',ofi.day_paid,'verified',ex.result='pass') else null end);
end $$;

revoke all on function crims_economy.l245_limit(uuid,smallint,timestamptz,text,timestamptz,integer,integer),crims_economy.l245_score(uuid),crims_economy.l245_gain(jsonb,integer),crims_economy.l245_service(jsonb,text),crims_economy.l245_exam_deal(),crims_economy.l245_exam_view(crims_economy.l245_exam),crims_economy.l245_apply(smallint,uuid,timestamptz,text,numeric,text) from public,anon,authenticated;
revoke all on function public.economy_official_state(smallint) from public,anon,authenticated;
grant execute on function public.economy_official_state(smallint) to authenticated;
