const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const pool=fs.readFileSync(__dirname+'/../dev/sinuca208.js','utf8'),h=fs.readFileSync(__dirname+'/../index.html','utf8'),sql=fs.readFileSync(__dirname+'/../supabase/migrations/20261225_219_sinuca.sql','utf8');assert(h.includes(pool.trim()));
const sent=[],C={console,Math,Date,performance,Map,S:{money:5000},A:{},sinView(){},esc:s=>s,l15Bet:()=>500,pay:()=>true,M:String,log(){},save(){},toast(){},l22CampRes(){},l43Sess:()=>({uid:'a'}),l43Tok:async()=>({uid:'a',at:'t'}),l43SafeErr:e=>e.message,l43Fetch:async(u,o)=>{sent.push([u,o.b]);return C.reply},document:{addEventListener(){}},window:{addEventListener(){}}};
vm.createContext(C);vm.runInContext(pool,C);const run=s=>vm.runInContext(s,C),plain=x=>JSON.parse(JSON.stringify(x));
run('function solo(bx,by,x,y,seq=3){const st=l208Rack();st.seq=seq;for(let i=2;i<10;i++)st.balls[i][3]=0;st.balls[0]=[0,bx,by,1];st.balls[1]=[1,x,y,1];return st}');
/* a bola sai exatamente na direção da linha, em qualquer força */
for(const p of [.4,.7,1])for(const off of [-18,-7,0,5,16]){C.p=p;C.a=Math.atan2(off,400);const v=run('(()=>{const g=l208Begin(solo(200,250,600,250),a,p);while(!g.first&&!l208Physics(g)){}return [g.vx[1],g.vy[1]]})()');
 const c=Math.cos(C.a),s=Math.sin(C.a),q=400*c-Math.sqrt(529-160000*s*s);assert(Math.abs(Math.atan2(v[1],v[0])-Math.atan2(-s*q,400-c*q))<1e-6)}
/* efeito */
const x=sy=>{C.sy=sy;return run('l208Solve(solo(300,250,500,250),0,.45,0,sy).balls[0][1]')};assert(x(1)>x(0)+80&&x(-1)<x(0)-80);
const sx=v=>{C.v=v;return run('l208Solve(solo(400,300,20,480),-Math.PI/2,.3,v,0).balls[0][1]')};assert(sx(1)>sx(0)&&sx(-1)<sx(0));
/* bola na mão: saída atrás da linha, mesa toda depois de falta, nunca sobre outra bola ou caçapa */
assert.equal(run('l208Hand(l208Rack())'),2);assert.equal(run('l208Free(l208Rack(),400,250)'),false);assert.equal(run('l208Free(l208Rack(),200,60)'),true);
const f=run('l208Solve(solo(100,250,900,60),Math.PI/2,.2)');assert.equal(f.hand,true);assert.equal(f.turn,1);C.f=f;assert.equal(run('l208Hand(f)'),1);assert.equal(run('l208Free(f,900,60)'),false);assert.equal(run('l208Free(f,14,14)'),false);
const sp=run('l208Spot(f,905,60)');assert(Math.hypot(sp[0]-900,sp[1]-60)>23);assert.equal(run('l208Hand(l208Solve(solo(300,250,500,250),0,.45))'),0);
/* deslizar gira a mira; sem mexer 5 px continua sendo toque */
run('L208UI.st=solo(300,250,800,100);L208UI.angle=0;s={x:700,y:200,t:0,path:0};l208Slide(s,{x:700,y:202},16)');assert.equal(run('L208UI.angle'),0);run('l208Slide(s,{x:700,y:300},32)');assert(Math.abs(run('L208UI.angle')-2*Math.atan(1/8))<.001);
/* online: manda efeito e lugar da branca; repete a tacada do adversário com o mesmo efeito */
(async()=>{
 run('L208UI.el=null;L208UI.owner="a";L208UI.mode="online";L208UI.net={id:"m",phase:"playing",side:0,state:l208Rack()};L208UI.st=l208Put(l208Rack(),200,100);l208OnlineShot(.5,.6,.2,-.4)');C.reply={phase:'idle'};await new Promise(r=>setTimeout(r,20));
 assert.deepEqual(plain(sent[0]),['/rest/v1/rpc/pool219_shot',{p_match:'m',p_seq:0,p_angle:.5,p_power:.6,p_sx:.2,p_sy:-.4,p_bx:200,p_by:100}]);
 run('L208UI.anim=null;L208UI.st=l208Rack();L208UI.net={id:"m",phase:"playing",state:L208UI.st};const nx=l208Solve(l208Rack(),0,1,.3,.4);l208ApplyNet({id:"m",phase:"playing",side:1,state:nx,last:{prev:l208Rack(),angle:0,power:1,sx:.3,sy:.4}})');assert.deepEqual([run('L208UI.anim.sx'),run('L208UI.anim.sy')],[.3,.4]);
 for(const t of ['auth.uid()','for update','Lugar da bola branca inválido','from public,anon,authenticated'])assert(sql.includes(t),t);
 console.log('PASS: sinuca com mira exata, efeito, bola na mão e tacada online');
})().catch(e=>{console.error(e);process.exit(1)});
