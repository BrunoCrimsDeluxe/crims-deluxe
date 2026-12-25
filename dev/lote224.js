/* Lote 224: diário local para conciliação transacional no servidor.
   Os valores são os saldos reais serializados pelo jogo, não uma segunda carteira.
   A origem informada pelo cliente é indício, nunca comprovação de recompensa legítima. */
const L224_MAX=512,L224_PROXIES=new WeakMap(),L224_RAW=new WeakMap();
let L224_SEQ=0,L224_GROUP=null,L224_CONTEXT="",L224_SUSPEND=0;
function l224Id(){return "e"+Date.now().toString(36)+"_"+(++L224_SEQ).toString(36)+"_"+Math.random().toString(36).slice(2,12)}
function l224Parts(v){
 const m=/^([+-]?)(\d+)(?:\.(\d+))?(?:e([+-]?\d{1,3}))?$/i.exec(String(v??0));
 if(!m||m[2].length+(m[3]||"").length>160)return null;
 const exp=Number(m[4]||0),frac=m[3]||"";let n=BigInt(m[2]+frac)*(m[1]==="-"?-1n:1n),scale=frac.length-exp;
 if(scale<0){n*=10n**BigInt(-scale);scale=0}
 return {n,scale}
}
function l224Dec(n,scale){
 const neg=n<0n;let d=(neg?-n:n).toString().padStart(scale+1,"0");
 if(scale)d=d.slice(0,-scale)+"."+d.slice(-scale).replace(/0+$/,"");
 return (neg?"-":"")+d.replace(/\.$/,"");
}
function l224Value(v){const p=l224Parts(v);return p?l224Dec(p.n,p.scale):null}
function l224Sum(values){
 let n=0n,scale=0;for(const v of values){const p=l224Parts(v);if(!p)return null;const k=Math.max(scale,p.scale);n=n*10n**BigInt(k-scale)+p.n*10n**BigInt(k-p.scale);scale=k}
 return l224Dec(n,scale)
}
function l224Account(o,k){
 if(k==="ccoin"){
  const c=o.l82||{},cc=c.cc??0,u=c.ccu;
  if(typeof u==="string"&&/^\d{1,160}$/.test(u)){let v=l224Dec(BigInt(u),12);if(Number(v)===Number(cc))return v}
  return l224Value(cc)
 }
 if(k==="carry"){const p=l224Parts(o.l214BankCarry??0);return p?l224Dec(p.n,p.scale+2):null}
 if(k==="fii")return l224Value(o.fii?.principal??0)
 if(k==="cdb")return l224Sum(Array.isArray(o.cdb)?o.cdb.map(x=>x?.principal??0):[])
 return l224Value(o[k]??0)
}
const L224_ACCOUNTS=["money","bank","fii","cdb","loan","carry","ccoin"];
function l224Snapshot(o){return Object.fromEntries(L224_ACCOUNTS.map(k=>[k,l224Account(o,k)]))}
function l224Origin(){
 if(L224_CONTEXT)return L224_CONTEXT;
 try{for(const line of String(new Error().stack||"").split("\n").slice(1)){
  const m=/^\s*at\s+(?:async\s+)?([\w$.]+)\s*\(/.exec(line)||/^([\w$.]+)@/.exec(line.trim());
  if(!m)continue;const n=m[1].replace(/^(Object|Proxy|A|Window)\./,"");
  if(!/^(l224|l214|Reflect|set$|get$|deleteProperty$|pay$|record$|tracked$|wrap$)/.test(n)&&/^[A-Za-z_$][\w$]{0,78}$/.test(n))return n;
 }}catch(e){}
 return "origem_nao_identificada"
}
function l224With(source,fn){const p=L224_CONTEXT,g=L224_GROUP;L224_CONTEXT=source;L224_GROUP=null;try{return fn()}finally{L224_CONTEXT=p;L224_GROUP=g}}
function l224Journal(o){
 if(!o.l224local||!Array.isArray(o.l224local.events))o.l224local={events:[],dropped:0};
 const j=o.l224local;
 if(j.events.length>L224_MAX){j.dropped=(Number(j.dropped)||0)+j.events.length-L224_MAX;j.events=j.events.slice(-L224_MAX)}
 return j
}
function l224Record(o,account,before,after,source){
 const tag227=l227Take();if(!source)source=L224_CONTEXT||tag227||(L224_SUSPEND||before===after?"":l224Origin());
 if(L224_SUSPEND||before===after)return;
 const j=l224Journal(o);
 if(before===null||after===null){j.dropped=Math.min(1000000000,(Number(j.dropped)||0)+1);return}
 if(!L224_GROUP||L224_GROUP.source!==source||L224_GROUP.owner!==o){
  const g={id:l224Id(),source,owner:o};L224_GROUP=g;queueMicrotask(()=>{if(L224_GROUP===g)L224_GROUP=null})
 }
 const last=j.events[j.events.length-1],day=Number(o.day)||0;
 // Renda contínua é uma janela de acumulação, não centenas de entradas artificiais por segundo.
 if(/^renda_passiva/.test(source)&&last&&!last.sealed&&last.account===account&&last.source===source&&last.after===before&&last.day===day){
  last.after=after;last.count=(last.count||1)+1;last.ts=Date.now();return
 }
 if(j.events.length>=L224_MAX){j.events.shift();j.dropped=Math.min(1000000000,(Number(j.dropped)||0)+1)}
 j.events.push({id:l224Id(),group:L224_GROUP.id,account,before,after,source,day,ts:Date.now(),count:1});
}
function l224Wrap(raw){
 if(!raw||typeof raw!=="object")return raw;
 if(L224_RAW.has(raw))return raw;
 if(L224_PROXIES.has(raw))return L224_PROXIES.get(raw);
 delete raw.l224journal; l224Journal(raw);
 const nested=new WeakMap(),un=x=>L224_RAW.get(x)||x;let root;
 function tracked(account,fn){
  if(S!==root||L224_SUSPEND)return fn();
  const b=l224Account(raw,account);const r=fn();l224Record(raw,account,b,l224Account(raw,account));return r
 }
 function wrap(obj,account,kind){
  obj=un(obj);if(!obj||typeof obj!=="object")return obj;
  if(nested.has(obj))return nested.get(obj);
  let p;
  const array=kind==="array";
  p=new Proxy(obj,{
   get(t,k,r){
    if(array&&typeof k==="string"&&["push","pop","shift","unshift","splice","sort","reverse","copyWithin","fill"].includes(k))
     return (...args)=>tracked(account,()=>{const v=Array.prototype[k].apply(t,args.map(un));return v===t?p:v});
    const v=Reflect.get(t,k,r);
    return array&&typeof k==="string"&&/^\d+$/.test(k)?wrap(v,account,"item"):v
   },
   set(t,k,v){const relevant=array||kind==="item"&&k==="principal"||account==="fii"&&k==="principal"||account==="ccoin"&&(k==="cc"||k==="ccu");
    const fn=()=>Reflect.set(t,k,un(v));return relevant?tracked(account,fn):fn()},
   deleteProperty(t,k){return tracked(account,()=>Reflect.deleteProperty(t,k))}
  });nested.set(obj,p);L224_RAW.set(p,obj);return p
 }
 function acc(k){return k==="l214BankCarry"?"carry":k==="l82"?"ccoin":["money","bank","loan","fii","cdb"].includes(k)?k:null}
 root=new Proxy(raw,{
  get(t,k,r){const v=Reflect.get(t,k,r);return k==="fii"?wrap(v,"fii","fii"):k==="cdb"?wrap(v,"cdb","array"):k==="l82"?wrap(v,"ccoin","ccoin"):v},
  set(t,k,v){const a=acc(k),fn=()=>Reflect.set(t,k,un(v));return a?tracked(a,fn):fn()},
  deleteProperty(t,k){const a=acc(k),fn=()=>Reflect.deleteProperty(t,k);return a?tracked(a,fn):fn()}
 });
 L224_RAW.set(root,raw);L224_PROXIES.set(raw,root);return root
}
function l224Seal(o){for(const e of l224Journal(o).events)e.sealed=true}
function l224Payload(o,base){
 const j=l224Journal(o),events=j.events.map(({sealed,...e})=>e);
 delete o.l224local;delete o.l224journal;
 o.l224journal={base:base||null,events,dropped:Math.min(1000000000,Math.max(0,Number(j.dropped)||0))}
 return o.l224journal
}
function l224Ack(o,j){
 if(!j||!Array.isArray(j.events))return;
 const p=l224Journal(o),ids=new Set(j.events.map(e=>e.id));p.events=p.events.filter(e=>!ids.has(e.id));
 p.dropped=Math.max(0,(Number(p.dropped)||0)-(Number(j.dropped)||0))
}
function l224Clear(o){delete o.l224journal;delete o.l224local;return o}
function l224Reset(before,next,source,finish){
 const old=l224Snapshot(before),j=l224Journal(before);
 next.l224local=j;S=l224Wrap(next);
 L224_SUSPEND++;try{if(finish)finish()}finally{L224_SUSPEND--}
 const raw=L224_RAW.get(S)||S,after=l224Snapshot(S);
 for(const k of L224_ACCOUNTS)l224Record(raw,k,old[k],after[k],source);
 return S
}
