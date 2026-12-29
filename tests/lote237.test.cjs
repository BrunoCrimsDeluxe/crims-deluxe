const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict'),path=require('node:path');
const root=path.resolve(__dirname,'..'),h=fs.readFileSync(root+'/index.html','utf8');
const js=fs.readFileSync(root+'/dev/lote237/lote237.js','utf8');
const sql=fs.readFileSync(root+'/dev/lote237/01_reset_mundo237.sql','utf8');
const readme=fs.readFileSync(root+'/dev/lote237/README.md','utf8');
let count=0;
for(const m of h.matchAll(/<script\b([^>]*)>([\s\S]*?)<\/script>/gi)){
 if(/\bsrc\s*=/.test(m[1])||/type=["']application\//.test(m[1]))continue;
 new vm.Script(m[2],{filename:'inline-'+(++count)+'.js'});
}
assert.equal(count,10);
assert.ok(Number(h.match(/<title>Crims Deluxe 3 · v(\d+)<\/title>/)[1])>=237);
assert.equal(h.match(/L43_VER="v(\d+)"/)[1],h.match(/<title>Crims Deluxe 3 · v(\d+)<\/title>/)[1]);
assert.ok(h.includes('l214ver='+h.match(/<title>Crims Deluxe 3 · v(\d+)<\/title>/)[1]));
assert.ok(h.includes('S.l214ver='+h.match(/<title>Crims Deluxe 3 · v(\d+)<\/title>/)[1]));
assert.ok(h.includes(js.trim()));assert.ok(h.includes('L81_LOG.unshift(["Lote 237"'));
assert.ok(h.includes('admin_reset_mundo_preview'));
assert.ok(h.includes('b:{confirma:"RESETAR MUNDO"}'));
assert.ok(sql.includes("search_path=''"));assert.ok(sql.includes('SECURITY DEFINER')||sql.includes('security definer'));
assert.ok(sql.includes("confirma is distinct from 'RESETAR MUNDO'"));
assert.ok(sql.includes('admin_reset_mundo_preview'));
assert.ok(sql.includes('l237_as_server'));
assert.ok(sql.includes('l236_progress'));
assert.ok(sql.includes('ledger224_entries'));
assert.ok(sql.includes('l233_asset'));
assert.ok(sql.includes('apagar_chat boolean default false'));
assert.ok(sql.includes('apagar_cartas boolean default false'));
assert.ok(sql.includes('apagar_gangs boolean default true'));
assert.ok(sql.includes('grant execute on function public.admin_reset_mundo'));
assert.ok(sql.includes('grant execute on function public.admin_reset_mundo_preview'));
assert.ok(!/grant execute on function crims_economy/.test(sql));
assert.ok(!/delete from auth\.users/i.test(sql));
assert.ok(sql.includes("cg_open('of')"));assert.ok(sql.includes("cg_open('au')"));
assert.ok(!/perform public\.cg_open\(\)/.test(sql));
assert.equal((sql.match(/delete from crims_economy\.l232_stock where user_id = p_alvo;/g)||[]).length,1);
for(const t of ['cd3_bb195','cd3_bb204','cd3_pool208'])assert.ok(sql.includes(t),t);
assert.ok(sql.includes("to_regclass('cd3_bb195.matches')"));
assert.ok(readme.includes('cd3_bb195'));assert.ok(readme.includes('cd3_pool208'));
assert.ok(readme.includes('RESETAR MUNDO'));assert.ok(readme.includes('pg_dump'));
assert.ok(readme.includes('admin_reset_mundo_preview'));

function sqlStatements(src){
 const noComment=src.replace(/--.*$/gm,'');
 const out=[];
 const re=/\b(delete\s+from|update)\s+([a-zA-Z_][\w\.]*)/gi;
 let m;
 while((m=re.exec(noComment))){
  if(/^update$/i.test(m[1]) && /do\s+$/i.test(noComment.slice(Math.max(0,m.index-4), m.index))) continue;
  const end=noComment.indexOf(';', m.index);
  const stmt=noComment.slice(m.index, end<0?noComment.length:end);
  out.push(stmt.replace(/\s+/g,' ').trim());
 }
 return out;
}
const dml=sqlStatements(sql);
assert.ok(dml.length>=70,'expected many DELETE/UPDATE statements, got '+dml.length);
for(const stmt of dml){
 if(!/\bwhere\b/i.test(stmt)) assert.fail('DELETE/UPDATE without WHERE: '+stmt);
}

const tables=[
 'saves','saves_hist','ranking','profiles','adm','adm_cmd','el_cand','el_voto','el_mand','el_res','dit_online',
 'pol_lei','pol_voto','gov','gov_gasto','lei_dep','lei_dep_voto','gw_war','gw_pts','gg_ataque','liga_temp','liga_time',
 'liga_jogo','liga_premio','liga_div','fut_liga','cg_tor','cg_insc','cg_match','cg_anuncio','cg_lista','cg_lista_hist',
 'cg_lista_editor','cg_carta','cg_loja','fb_tor','fb_insc','fb_match','cs_copa','cs_insc','cv_tor','cv_insc','cv_match',
 'cq_mesa','cq_lugar','hc_heroi','hc_fila','hc_luta','viz_casa','viz_assoc','viz_acao','bolsa_pos','bolsa_trade',
 'bolsa_tick','bolsa_ativo','farm_lote','mapa_casa','mapa_on','jogador_on','chat_msg','rua_msg','mg_gang','mg_mem',
 'mg_conv','saves_audit_log','l227_cfg','l227_sistema','l227_conta','l227_limite','l227_registro','l227_sorteio',
 'l231_config','l231_visits','l231_rejections','l232_config','l232_cdb','l232_fii','l232_stock','l232_league_claim',
 'l232_lot_ticket','l232_lot_round','l232_permits','l232_receipts','l233_config','l233_catalog','l233_asset',
 'l233_batch','l233_stock','l233_shift','l233_job_xp','l233_dart','l233_quota','l236_config','l236_progress',
 'l236_permits','l236_receipts','l236_rejections','ledger224_batches','ledger224_entries','save_financial_history',
 'cd3_bb195','cd3_bb204','cd3_pool208'
];
for(const t of tables)assert.ok(sql.includes("'"+t+"'"),'missing table '+t);

const notices=[];
const c={
 console,Date,Math,JSON,Number,toast:m=>notices.push(m),adminOn:()=>true,l43Tok:async()=>({uid:'adm',at:'t'}),
 l43Sess:()=>({uid:'adm'}),l43Fetch:async(path,o)=>{
  if(String(path).includes('preview'))return {contas:7,saves:7,tabelas:[{schema:'public',tabela:'saves',classe:'RESET',acao:'x',padrao:'sempre',linhas:7},{schema:'public',tabela:'chat_msg',classe:'OPTION',acao:'x',padrao:'manter',linhas:3}]};
  c.called=o&&o.b;return 7;
 },
 uiShow:async()=> 'RESETAR MUNDO',l43Set:()=>{},l51Check:async()=>{},R:()=>{},
 l87AdmCards:()=>'<div class="card l30-adm l87-adm l87-mundo"><h2>old</h2></div>',
 B:(label,action)=>'<button data-a="'+action+'">'+label+'</button>',
 ADMIN_ACTIONS:new Set(),A:{},L81_LOG:[]
};
vm.createContext(c);vm.runInContext(js,c);
assert.equal(typeof c.A.l237Preview,'function');
assert.ok(c.l237MundoCard().includes('l237Preview'));
assert.ok(c.l87AdmCards().includes('Prévia do reset'));
assert.equal(c.L81_LOG[0][0],'Lote 237');
console.log('PASS: v237 syntax, reset SQL markers, preview card, compatible confirma payload');
