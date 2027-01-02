-- Lote 252: troca apenas os nomes de clubes de IA e referências esportivas.
CREATE OR REPLACE FUNCTION public.liga_nova()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t integer; nomes text[] := array['Torvix','Velzun','Kervan','Orvex','Nimbro','Zantor','Ravixo','Veldar','Drevan','Noxira','Lumvex','Vortan','Altrix','Zerion','Morvex','Bravon','Silvok','Nexaro','Dazur','Solvix','Cavren','Vireon','Tarvix','Eldron','Nevora','Auvex','Corvyn','Rulven','Jorvix','Tavren','Fenvor','Kaldor','Odrin','Velmox','Zavren'];
  lo integer[] := array[72,60,50]; amp integer[] := array[25,23,22];
  sl integer[]; r integer; i integer; a integer; b integer; tmp integer; n integer := 10; s integer;
begin
  if coalesce(current_setting('request.jwt.claims', true), '') <> '' then return null; end if;
  insert into public.liga_temp default values returning id into t;
  nomes := (select array_agg(x order by random()) from unnest(nomes) x);
  for i in 0..29 loop
    s := i / 10;
    insert into public.liga_time (temporada, slot, nome, forca) values (t, i, nomes[i+1], lo[s+1] + floor(random()*amp[s+1])::integer);
  end loop;
  for s in 0..2 loop
    sl := array[0,1,2,3,4,5,6,7,8,9];
    for r in 0..(n-2) loop
      for i in 0..(n/2-1) loop
        a := s*10 + sl[i+1]; b := s*10 + sl[n-i];
        if r % 2 = 1 then tmp := a; a := b; b := tmp; end if;
        insert into public.liga_jogo (temporada, rodada, casa, fora) values (t, r+1, a, b);
        insert into public.liga_jogo (temporada, rodada, casa, fora) values (t, r+1+(n-1), b, a);
      end loop;
      sl := array[sl[1], sl[n]] || sl[2:n-1];
    end loop;
  end loop;
  perform public.liga_sync(t);
  return t;
end $function$;
DO $renomear$
DECLARE nomes jsonb := $map${"Flamengo":"Torvix","Palmeiras":"Velzun","Corinthians":"Kervan","São Paulo":"Orvex","Santos":"Nimbro","Vasco da Gama":"Zantor","Fluminense":"Ravixo","Botafogo":"Veldar","Grêmio":"Drevan","Internacional":"Noxira","Cruzeiro":"Lumvex","Atlético Mineiro":"Vortan","Athletico Paranaense":"Altrix","Bahia":"Zerion","Fortaleza":"Morvex","Sport Recife":"Bravon","Ceará":"Silvok","Coritiba":"Nexaro","Goiás":"Dazur","Red Bull Bragantino":"Solvix","Vitória":"Cavren","Juventude":"Vireon","Criciúma":"Tarvix","América Mineiro":"Eldron","Atlético Goianiense":"Nevora","Cuiabá":"Auvex","Chapecoense":"Corvyn","Ponte Preta":"Rulven","Guarani":"Jorvix","Avaí":"Tavren","Figueirense":"Fenvor","Paysandu":"Kaldor","Remo":"Odrin","CRB":"Velmox","Náutico":"Zavren"}$map$::jsonb;
BEGIN
  -- O nome de um campeão real é preservado inclusive em caso de homônimo.
  UPDATE public.liga_temp t SET
    campeao = CASE WHEN nomes ? t.campeao AND EXISTS (SELECT 1 FROM public.liga_time lt WHERE lt.temporada=t.id AND lt.slot BETWEEN 0 AND 9 AND lt.nome=t.campeao AND lt.user_id IS NULL) AND NOT EXISTS (SELECT 1 FROM public.liga_time lt WHERE lt.temporada=t.id AND lt.slot BETWEEN 0 AND 9 AND lt.nome=t.campeao AND lt.user_id IS NOT NULL) THEN nomes->>t.campeao ELSE t.campeao END,
    campeao_b = CASE WHEN nomes ? t.campeao_b AND EXISTS (SELECT 1 FROM public.liga_time lt WHERE lt.temporada=t.id AND lt.slot BETWEEN 10 AND 19 AND lt.nome=t.campeao_b AND lt.user_id IS NULL) AND NOT EXISTS (SELECT 1 FROM public.liga_time lt WHERE lt.temporada=t.id AND lt.slot BETWEEN 10 AND 19 AND lt.nome=t.campeao_b AND lt.user_id IS NOT NULL) THEN nomes->>t.campeao_b ELSE t.campeao_b END,
    campeao_c = CASE WHEN nomes ? t.campeao_c AND EXISTS (SELECT 1 FROM public.liga_time lt WHERE lt.temporada=t.id AND lt.slot BETWEEN 20 AND 29 AND lt.nome=t.campeao_c AND lt.user_id IS NULL) AND NOT EXISTS (SELECT 1 FROM public.liga_time lt WHERE lt.temporada=t.id AND lt.slot BETWEEN 20 AND 29 AND lt.nome=t.campeao_c AND lt.user_id IS NOT NULL) THEN nomes->>t.campeao_c ELSE t.campeao_c END
  WHERE t.fim AND (nomes ? t.campeao OR nomes ? t.campeao_b OR nomes ? t.campeao_c);

  -- Altera exclusivamente o texto de resultados, sem tocar valor, visto, IDs e datas.
  WITH partes AS (
    SELECT p.id,p.temporada,regexp_match(p.txt,'^(Série [ABC] R[0-9]+: )(.+) ([0-9]+ × [0-9]+) (.+)$') AS a
    FROM public.liga_premio p WHERE p.txt LIKE 'Série %'
  ), novos AS (
    SELECT p.id, p.a[1] ||
      CASE WHEN nomes ? p.a[2] AND NOT EXISTS (SELECT 1 FROM public.liga_time t WHERE t.temporada=p.temporada AND t.user_id IS NOT NULL AND t.nome=p.a[2]) THEN nomes->>p.a[2] ELSE p.a[2] END ||
      ' ' || p.a[3] || ' ' ||
      CASE WHEN nomes ? p.a[4] AND NOT EXISTS (SELECT 1 FROM public.liga_time t WHERE t.temporada=p.temporada AND t.user_id IS NOT NULL AND t.nome=p.a[4]) THEN nomes->>p.a[4] ELSE p.a[4] END AS txt
    FROM partes p WHERE p.a IS NOT NULL
  )
  UPDATE public.liga_premio p SET txt=n.txt FROM novos n WHERE p.id=n.id AND p.txt IS DISTINCT FROM n.txt;

  UPDATE public.liga_time SET nome=nomes->>nome
  WHERE user_id IS NULL AND nomes ? nome;
END
$renomear$;
