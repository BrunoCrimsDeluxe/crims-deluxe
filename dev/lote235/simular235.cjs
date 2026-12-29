#!/usr/bin/env node
// Before/after payback and profit/hour for verified businesses and factory products.
const BIZ=[
 ['bar','Bar',15000,1200],['club','Boate',40000,3800],['cas','Cassino',90000,9000],['lav','Lavanderia',150000,14000],
 ['pad','Padaria',8000,700],['res','Restaurante',30000,2800],['pos','Posto de gasolina',70000,6000],['hot','Hotel',120000,11000]
];
const FAC={br:['Cervejaria',20000],fvod:['Destilaria de vodka',25000],frum:['Engenho de rum',35000],fwhi:['Destilaria de whisky',60000],fvin:['Vinícola',45000],ff:['Fábrica de alimentos',30000]};
const PROD_BEFORE=[
 ['lag','Cerveja Lager','br',1500,220,30],['ipa','Cerveja IPA','br',3000,480,45],['sto','Cerveja Stout','br',5000,850,60],
 ['vod','Vodka','fvod',5000,900,60],['rum','Rum','frum',6500,1100,70],['whi','Whisky','fwhi',10000,1500,90],['vin','Vinho','fvin',12000,1800,100],
 ['pao','Pão','ff',800,120,25],['mas','Massas','ff',2000,260,40],['car','Carne processada','ff',4000,520,60],['sob','Sobremesas','ff',3000,400,45]
];
const PRICE_AFTER={mas:1750,car:3500,sob:2700};
const PERIOD=20/60; // hours
const QUOTA_PER_HOUR=6*(60/20); // 18 starts/hour account-wide after L234

const r2=x=>Math.round(Number(x)*100)/100;
const bizCost=(price,lv)=>Math.floor(price*0.65*Math.pow(1.7,lv));
function investedBiz(price,lv){let s=0;for(let i=0;i<lv;i++)s+=bizCost(price,i);return s}
function incomeBefore(base,lv,cap){return r2((base*1.5*lv+cap*0.015)*4)}
function incomeAfter(base,lv,cap){return r2((base*1.5*lv+cap*0.015)*0.45)}
function facCost(price,lv){return Math.round(price*0.6*Math.pow(1.45,lv))}
function investedFac(price,lv){let s=0;for(let i=0;i<lv;i++)s+=facCost(price,i);return s}
function sellUnit(baseIncome){return Math.round(baseIncome*0.85)}
function hours(n){return n.toFixed(2).replace('.',',')}
function money(n){return r2(n).toLocaleString('pt-BR',{minimumFractionDigits:2,maximumFractionDigits:2})}
function pad(s,n){s=String(s);return s.length>=n?s:s+' '.repeat(n-s.length)}
function padr(s,n){s=String(s);return s.length>=n?s:' '.repeat(n-s.length)+s}

function batchBefore(p,lv){
 const qty=lv*10,cost=p[3]+50*lv,sell=sellUnit(p[4])*qty;
 const dur=Math.max(10,Math.round(p[5]/(1+0.08*(lv-1))));
 return {qty,cost,sell,dur,margin:sell/cost,profit:sell-cost,pph:(sell-cost)*(3600/dur)};
}
function batchAfter(p,lv){
 const bp=PRICE_AFTER[p[0]]??p[3],qty=lv*10,cost=(bp+50)*lv,sell=sellUnit(p[4])*qty;
 const dur=Math.max(10,Math.round(p[5]*lv/(1+0.08*(lv-1))));
 const rawPph=(sell-cost)*(3600/dur);
 const capPph=(sell-cost)*Math.min(3600/dur,QUOTA_PER_HOUR);
 return {qty,cost,sell,dur,margin:sell/cost,profit:sell-cost,pph:rawPph,capped:capPph};
}

const lines=[];
function out(s=''){lines.push(s);console.log(s)}

out('Lote 235 · simulação de negócios e fábricas verificadas');
out('Dia de jogo = 20 min reais. Dardos e expedientes fora desta conta.');
out('');
out('=== NEGÓCIOS · retorno do nível 1 e lucro/hora ===');
out([pad('Negócio',18),padr('Custo L1',12),padr('Antes /h',12),padr('Antes h',9),padr('Depois /h',12),padr('Depois h',9)].join(' '));
for(const [k,label,price,inc] of BIZ){
 const cap=investedBiz(price,1),cost=bizCost(price,0);
 const b=incomeBefore(inc,1,cap),a=incomeAfter(inc,1,cap);
 out([pad(label,18),padr(money(cost),12),padr(money(b*3),12),padr(hours(cost/(b*3)),9),padr(money(a*3),12),padr(hours(cost/(a*3)),9)].join(' '));
}
out('');
out('=== NEGÓCIOS · todos os níveis (depois) ===');
out([pad('Negócio',18),padr('Nv',3),padr('Custo nv',12),padr('Investido',12),padr('Renda/dia',12),padr('Lucro/h',12),padr('Retorno h',10),padr('Upgrade h',10)].join(' '));
for(const [k,label,price,inc] of BIZ){
 for(let lv=1;lv<=10;lv++){
  const up=bizCost(price,lv-1),cap=investedBiz(price,lv),y=incomeAfter(inc,lv,cap);
  const prev=lv===1?0:incomeAfter(inc,lv-1,investedBiz(price,lv-1));
  const pay=cap/(y*3),upgrade=lv===1?pay:up/((y-prev)*3);
  out([pad(label,18),padr(lv,3),padr(money(up),12),padr(money(cap),12),padr(money(y),12),padr(money(y*3),12),padr(hours(pay),10),padr(hours(upgrade),10)].join(' '));
 }
}
out('');
out('=== FÁBRICAS · margem, duração e lucro/hora por produto e nível ===');
out([pad('Produto',18),padr('Nv',3),padr('Antes cst',11),padr('Antes m',8),padr('Antes /h',12),padr('Depois cst',11),padr('Depois m',8),padr('Depois s',8),padr('Depois /h',12),padr('Teto /h',12)].join(' '));
for(const p of PROD_BEFORE){
 for(let lv=1;lv<=10;lv++){
  const b=batchBefore(p,lv),a=batchAfter(p,lv);
  out([pad(p[1],18),padr(lv,3),padr(money(b.cost),11),padr(b.margin.toFixed(2).replace('.',','),8),padr(money(b.pph),12),padr(money(a.cost),11),padr(a.margin.toFixed(2).replace('.',','),8),padr(a.dur,8),padr(money(a.pph),12),padr(money(a.capped),12)].join(' '));
 }
}
out('');
out('=== FÁBRICAS · retorno do investimento da linha (melhor produto da linha, teto de 18 lotes/h) ===');
const best={};
for(const p of PROD_BEFORE){
 for(const lv of [1,10]){
  const a=batchAfter(p,lv);
  const key=p[2]+':'+lv;
  if(!best[key]||a.capped>best[key].capped)best[key]={label:FAC[p[2]][0],prod:p[1],lv,inv:investedFac(FAC[p[2]][1],lv),capped:a.capped,margin:a.margin};
 }
}
out([pad('Linha',24),padr('Nv',3),padr('Investido',12),padr('Produto',18),padr('Lucro/h',12),padr('Retorno h',10)].join(' '));
for(const k of Object.keys(best)){
 const x=best[k];
 out([pad(x.label,24),padr(x.lv,3),padr(money(x.inv),12),padr(x.prod,18),padr(money(x.capped),12),padr(hours(x.inv/x.capped),10)].join(' '));
}
out('');
out('Notas: lucro/h de fábrica assume uma linha sempre ocupada. "Teto /h" aplica o limite de 18 inícios/hora da conta a essa linha sozinha.');
out('Margem = venda ÷ custo do lote. Venda = 85% do preço de referência, arredondado por unidade.');

if(process.argv.includes('--json')){
 const payload={businesses:[],products:[]};
 for(const [k,label,price,inc] of BIZ){
  const cost=bizCost(price,0),cap=investedBiz(price,1);
  payload.businesses.push({k,label,cost,beforePayH:cost/(incomeBefore(inc,1,cap)*3),afterPayH:cost/(incomeAfter(inc,1,cap)*3),beforePph:incomeBefore(inc,1,cap)*3,afterPph:incomeAfter(inc,1,cap)*3});
 }
 for(const p of PROD_BEFORE)for(const lv of [1,10])payload.products.push({k:p[0],lv,before:batchBefore(p,lv),after:batchAfter(p,lv)});
 process.stdout.write(JSON.stringify(payload));
}
