-- Lote 219: sinuca com efeito, bola na mão e batida exata. Só acrescenta funções; as do Lote 208 continuam iguais.
begin;
-- Mesma conta de l208Begin/l208Physics (dev/sinuca208.js). Mudar as duas juntas.
create or replace function cd3_pool208.solve2(st jsonb,ang double precision,power double precision,p_sx double precision,p_sy double precision) returns jsonb language plpgsql immutable set search_path='' as $$
declare x float8[]:=array_fill(0::float8,array[10]);y float8[]:=array_fill(0::float8,array[10]);vx float8[]:=array_fill(0::float8,array[10]);vy float8[]:=array_fill(0::float8,array[10]);alive boolean[]:=array_fill(false,array[10]);
 pots int[]:='{}';i int;j int;k int;q int;n int;v jsonb;h float8;t float8;top float8;dx float8;dy float8;d2 float8;d float8;rx float8;ry float8;a float8;m float8;nx float8;ny float8;ov float8;cl float8;imp float8;
 sx float8:=p_sx;fx float8:=0;fy float8:=0;first_contact int:=0;low int:=9;live boolean;hold boolean;scratch boolean;foul boolean;won boolean;valid boolean;qx float8;qy float8;turn_no int:=(st->>'turn')::int;seq_no int:=(st->>'seq')::int;balls jsonb:='[]';msg text;speed float8;
begin
 for i in 1..10 loop v:=st->'balls'->(i-1);x[i]:=(v->>1)::float8;y[i]:=(v->>2)::float8;alive[i]:=(v->>3)='1';end loop;
 for i in 2..10 loop if alive[i] then low:=i-1;exit;end if;end loop;
 speed:=60+power*1440;vx[1]:=cos(ang)*speed;vy[1]:=sin(ang)*speed;
 for k in 1..540 loop
  top:=0;for i in 1..10 loop top:=greatest(top,vx[i]*vx[i]+vy[i]*vy[i]);end loop;
  n:=greatest(1,least(4,ceil(sqrt(top)/360)::int));h:=1::float8/90/n;
  for q in 1..n loop
   for i in 1..10 loop
    if not alive[i] then continue;end if;
    x[i]:=x[i]+vx[i]*h;y[i]:=y[i]+vy[i]*h;
    if (x[i]<22 or x[i]>978 or abs(x[i]-500)<22) and (y[i]<22 or y[i]>478) then alive[i]:=false;vx[i]:=0;vy[i]:=0;pots:=array_append(pots,i-1);if i=1 then fx:=0;fy:=0;end if;continue;end if;
    if x[i]<11.5 then x[i]:=11.5;t:=abs(vx[i]);vx[i]:=t*.83::float8;if i=1 and t>0 then vy[1]:=vy[1]-sx*t*.5;sx:=sx*.5;fx:=fx*-.5;end if;
    elsif x[i]>988.5 then x[i]:=988.5;t:=abs(vx[i]);vx[i]:=-t*.83::float8;if i=1 and t>0 then vy[1]:=vy[1]+sx*t*.5;sx:=sx*.5;fx:=fx*-.5;end if;end if;
    if y[i]<11.5 then y[i]:=11.5;t:=abs(vy[i]);vy[i]:=t*.83::float8;if i=1 and t>0 then vx[1]:=vx[1]+sx*t*.5;sx:=sx*.5;fy:=fy*-.5;end if;
    elsif y[i]>488.5 then y[i]:=488.5;t:=abs(vy[i]);vy[i]:=-t*.83::float8;if i=1 and t>0 then vx[1]:=vx[1]-sx*t*.5;sx:=sx*.5;fy:=fy*-.5;end if;end if;
   end loop;
   for i in 1..9 loop if not alive[i] then continue;end if;
    for j in i+1..10 loop if not alive[j] then continue;end if;
     dx:=x[j]-x[i];if dx>=23 or dx<=-23 then continue;end if;dy:=y[j]-y[i];d2:=dx*dx+dy*dy;if d2>=529 then continue;end if;
     rx:=vx[j]-vx[i];ry:=vy[j]-vy[i];a:=rx*rx+ry*ry;m:=dx*rx+dy*ry;t:=0;
     if m<0 then t:=least(h,(m+sqrt(m*m-a*(d2-529)))/a);x[i]:=x[i]-vx[i]*t;y[i]:=y[i]-vy[i]*t;x[j]:=x[j]-vx[j]*t;y[j]:=y[j]-vy[j]*t;dx:=x[j]-x[i];dy:=y[j]-y[i];end if;
     d:=sqrt(dx*dx+dy*dy);nx:=case when d>.00001 then dx/d else 1 end;ny:=case when d>.00001 then dy/d else 0 end;ov:=case when d<23 then (23-d)/2+.0005 else 0 end;
     x[i]:=x[i]-nx*ov;y[i]:=y[i]-ny*ov;x[j]:=x[j]+nx*ov;y[j]:=y[j]+ny*ov;
     cl:=(vx[i]-vx[j])*nx+(vy[i]-vy[j])*ny;
     if cl>0 then imp:=cl*.97;if i=1 and first_contact=0 then first_contact:=j-1;fx:=vx[1]*p_sy*.45;fy:=vy[1]*p_sy*.45;end if;
      vx[i]:=vx[i]-nx*imp;vy[i]:=vy[i]-ny*imp;vx[j]:=vx[j]+nx*imp;vy[j]:=vy[j]+ny*imp;end if;
     if t>0 then x[i]:=x[i]+vx[i]*t;y[i]:=y[i]+vy[i]*t;x[j]:=x[j]+vx[j]*t;y[j]:=y[j]+vy[j]*t;end if;
    end loop;
   end loop;
  end loop;
  live:=false;
  for i in 1..10 loop
   hold:=false;if i=1 then vx[1]:=vx[1]+fx*.06;vy[1]:=vy[1]+fy*.06;fx:=fx*.94;fy:=fy*.94;hold:=fx*fx+fy*fy>=1600;end if;
   vx[i]:=vx[i]*.985;vy[i]:=vy[i]*.985;
   if vx[i]*vx[i]+vy[i]*vy[i]<49 and not hold then vx[i]:=0;vy[i]:=0;if i=1 then fx:=0;fy:=0;end if;else live:=true;end if;
  end loop;
  if not live then exit;end if;
 end loop;
 scratch:=0=any(pots);foul:=first_contact<>low or scratch;won:=not foul and 9=any(pots);
 -- mesma ordem do navegador: primeiro a 9, depois a branca
 foreach i in array array[10,1] loop
  if alive[i] or (i=10 and not (foul and 9=any(pots))) then continue;end if;
  for k in 0..39 loop
   qx:=case when k=0 then case when i=1 then 250 else 750 end else 50+(k%10)*95 end;qy:=case when k=0 then 250 else 65+(k/10)*120 end;
   valid:=true;for j in 1..10 loop if j<>i and alive[j] and (x[j]-qx)*(x[j]-qx)+(y[j]-qy)*(y[j]-qy)<=576 then valid:=false;exit;end if;end loop;
   if valid then x[i]:=qx;y[i]:=qy;alive[i]:=true;exit;end if;
  end loop;
 end loop;
 for i in 1..10 loop balls:=balls||jsonb_build_array(jsonb_build_array(i-1,x[i],y[i],case when alive[i] then 1 else 0 end));end loop;
 msg:=case when won then 'Bola 9 encaçapada!' when foul then 'Falta · bola na mão para o adversário.' when cardinality(pots)>0 then 'Boa tacada · continue.' else 'Tacada sem encaçapar · troque a vez.' end;
 return jsonb_build_object('balls',balls,'turn',case when not foul and cardinality(pots)>0 then turn_no else 1-turn_no end,'winner',case when won then turn_no else null end,'seq',seq_no+1,'hand',foul,'msg',msg);
end $$;
-- Tacada nova: confere vez, sequência, efeito e lugar da branca. O cliente nunca manda resultado.
create or replace function cd3_pool208.shot2(p_match uuid,p_seq integer,p_angle double precision,p_power double precision,p_sx double precision,p_sy double precision,p_bx double precision,p_by double precision) returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();g cd3_pool208.matches%rowtype;side_no int;st jsonb;new_state jsonb;w uuid;allow_score boolean;first_shot boolean;sx float8:=coalesce(p_sx,0);sy float8:=coalesce(p_sy,0);
begin
 if u is null then raise exception 'Sessão necessária' using errcode='42501';end if;
 select * into g from cd3_pool208.matches where id=p_match and (a=u or b=u) for update;
 if not found then raise exception 'Sala indisponível' using errcode='42501';end if;
 side_no:=case when g.a=u then 0 else 1 end;
 if g.phase='playing' then
  if g.touched_a<now()-interval '120 seconds' or g.touched_b<now()-interval '120 seconds' then update cd3_pool208.matches set phase='abandoned',finished=now() where id=g.id returning * into g;
  elsif p_seq=(g.state->>'seq')::int and side_no=(g.state->>'turn')::int then
   if p_angle is null or p_power is null or not(p_angle between -pi() and pi()) or not(p_power between 0.03 and 1) or not(sx*sx+sy*sy<=1.01) then raise exception 'Tacada inválida';end if;
   st:=g.state;first_shot:=p_seq=0;
   if p_bx is not null and p_by is not null and (first_shot or coalesce((st->>'hand')::boolean,false)) then
    if not(p_bx between 11.5 and case when first_shot then 250 else 988.5 end) or not(p_by between 11.5 and 488.5)
     or ((p_bx<22 or p_bx>978 or abs(p_bx-500)<22) and (p_by<22 or p_by>478))
     or exists(select 1 from jsonb_array_elements(st->'balls') e where (e->>0)<>'0' and (e->>3)='1' and ((e->>1)::float8-p_bx)^2+((e->>2)::float8-p_by)^2<529) then raise exception 'Lugar da bola branca inválido';end if;
    st:=jsonb_set(st,'{balls,0}',jsonb_build_array(0,p_bx,p_by,1));
   end if;
   new_state:=cd3_pool208.solve2(st,p_angle,p_power,sx,sy);
   if (new_state->>'winner') is not null then
    w:=case when (new_state->>'winner')::int=0 then g.a else g.b end;
    perform pg_advisory_xact_lock(hashtextextended(least(g.a,g.b)::text||greatest(g.a,g.b)::text,208));
    select not exists(select 1 from cd3_pool208.matches m where m.counted and ((m.a=g.a and m.b=g.b) or (m.a=g.b and m.b=g.a)) and (m.finished at time zone 'America/Sao_Paulo')::date=(now() at time zone 'America/Sao_Paulo')::date) into allow_score;
   end if;
   update cd3_pool208.matches set state=new_state,last=jsonb_build_object('prev',st,'angle',p_angle,'power',p_power,'sx',sx,'sy',sy),phase=case when w is not null then 'finished' when (new_state->>'seq')::int>=120 then 'abandoned' else 'playing' end,winner=w,counted=coalesce(allow_score,false),finished=case when w is not null or (new_state->>'seq')::int>=120 then now() else null end,touched_a=case when side_no=0 then now() else touched_a end,touched_b=case when side_no=1 then now() else touched_b end where id=g.id returning * into g;
  end if;
 end if;
 return jsonb_build_object('phase',g.phase,'id',g.id,'side',side_no,'names',jsonb_build_array(g.nick_a,g.nick_b),'state',g.state,'last',g.last);
end $$;
create or replace function public.pool219_shot(p_match uuid,p_seq integer,p_angle double precision,p_power double precision,p_sx double precision default 0,p_sy double precision default 0,p_bx double precision default null,p_by double precision default null) returns jsonb language sql security invoker set search_path='' as $$
 select cd3_pool208.shot2(p_match,p_seq,p_angle,p_power,p_sx,p_sy,p_bx,p_by)
$$;
revoke all on function cd3_pool208.solve2(jsonb,double precision,double precision,double precision,double precision),cd3_pool208.shot2(uuid,integer,double precision,double precision,double precision,double precision,double precision,double precision),public.pool219_shot(uuid,integer,double precision,double precision,double precision,double precision,double precision,double precision) from public,anon,authenticated;
grant execute on function cd3_pool208.shot2(uuid,integer,double precision,double precision,double precision,double precision,double precision,double precision),public.pool219_shot(uuid,integer,double precision,double precision,double precision,double precision,double precision,double precision) to authenticated;
commit;
