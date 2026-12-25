const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const h=fs.readFileSync(__dirname+'/../index.html','utf8');
const a=h.indexOf('const L218={'),b=h.indexOf('try{L81_LOG.unshift(["Lote 218"');assert(a>0&&b>a);
/* telas dos quatro jogos e um navegador de mentira */
const cls=new Set(),vars={},ev={},calls=[],timers=[];
const body={classList:{contains:c=>cls.has(c),toggle:(c,v)=>v?cls.add(c):cls.delete(c)},style:{setProperty:(k,v)=>vars[k]=v}};
const doc={body,activeElement:null,fullscreenElement:null,querySelector:()=>C.bb,addEventListener:(k,f)=>ev[k]=f,documentElement:{},exitFullscreen:async()=>{calls.push('sair');doc.fullscreenElement=null}};
const C={document:doc,window:{addEventListener:(k,f)=>ev[k]=f},matchMedia:()=>({matches:C.coarse}),coarse:true,innerWidth:390,innerHeight:844,bb:null,
 screen:{orientation:{lock:async o=>calls.push(o),unlock:()=>calls.push('soltar')}},console,setTimeout:f=>timers.push(f),clearTimeout(){},
 HC:{el:null},L208UI:{el:null},FB7G:null,hcOpen(){C.HC.el={}},hcClose(){C.HC.el=null},l117Open(){C.FB7G={el:{}}},l117CloseNow(){C.FB7G=null},l208Open(){C.L208UI.el={querySelector:()=>null}},l208Close(){C.L208UI.el=null}};
vm.createContext(C);vm.runInContext(h.slice(a,b),C);
const run=()=>timers.splice(0).forEach(f=>f()),has=(...x)=>x.map(c=>cls.has('l218-'+c)),tick=()=>new Promise(r=>setImmediate(r));
(async()=>{
 /* iPhone: sem tela cheia do navegador, gira em pé e encaixa ao virar */
 for(const [o,c] of [['hcOpen','hcClose'],['l117Open','l117CloseNow'],['l208Open','l208Close']]){
  C[o]();assert.deepEqual(has('on','land','rot'),[true,true,true],o);assert.equal(vars['--l218w'],'844px');
  C.innerWidth=844;C.innerHeight=390;ev.resize();assert.deepEqual(has('land','rot'),[true,false]);C.innerWidth=390;C.innerHeight=844;
  C[c]();assert.deepEqual(has('on','land','rot'),[false,false,false],c);run()}
 C.bb={};C.l218Sync();assert.deepEqual(has('land','rot'),[true,true],'basquete');
 /* toque com a tela girada: o ponto volta para as medidas do jogo */
 const el={getBoundingClientRect:()=>({left:100,right:300,top:50,bottom:450,width:200,height:400})};
 assert.deepEqual({...C.l218Pt(el,290,60)},{x:10,y:10,w:400,h:200});
 /* digitando em pé não gira */
 doc.activeElement={tagName:'INPUT',type:'text'};ev.focusin();assert.deepEqual(has('land','rot'),[false,false]);doc.activeElement=null;ev.focusout();run();assert.deepEqual(has('land','rot'),[true,true]);
 C.bb=null;C.l218Sync();run();calls.length=0;
 assert.deepEqual({...C.l218Pt(el,110,60)},{x:10,y:10,w:200,h:400});
 /* Android: tela cheia, trava na horizontal e solta ao fechar */
 doc.documentElement.requestFullscreen=async()=>{calls.push('cheia');doc.fullscreenElement={}};
 C.hcOpen();run();await tick();assert.deepEqual(calls,['cheia','landscape']);C.hcClose();run();assert.deepEqual(calls.slice(2),['soltar','sair']);
 /* quem sai da tela cheia por conta própria não é levado de volta */
 calls.length=0;C.hcOpen();run();await tick();doc.fullscreenElement=null;ev.fullscreenchange();ev.pointerup();await tick();assert.deepEqual(calls,['cheia','landscape']);C.hcClose();run();
 /* lutadores ficam entre os controles */
 C.HC.touch=true;C.hcOpen();assert.equal(C.l218Pad(),144);C.hcClose();assert.equal(C.l218Pad(),0);run();
 /* computador fica como está */
 cls.add('pc');C.coarse=false;C.hcOpen();assert.deepEqual(has('land','rot'),[false,false]);
 /* a partida de basquete avisa ao começar e ao acabar */
 assert.equal(h.split('try{l218Sync()}catch(e){}\n').length-1,2);
 console.log('PASS: jogos em tela cheia na horizontal');
})().catch(e=>{console.error(e);process.exit(1)});
