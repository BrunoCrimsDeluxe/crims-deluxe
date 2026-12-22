const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const h=fs.readFileSync(__dirname+'/../index.html','utf8'),pool=fs.readFileSync(__dirname+'/../dev/sinuca208.js','utf8'),map=fs.readFileSync(__dirname+'/../dev/mapa208.js','utf8');
assert(h.includes(pool.trim()));assert(h.includes(map.trim()));assert(h.includes('v208</title>'));assert(h.includes('.p208 canvas{width:100%;height:auto!important;'));assert(h.includes('sin:"9 bolas"'));assert(h.includes('data-p208="full"'));assert(h.includes('requestFullscreen()'));assert(h.includes('container-type:size'));assert(h.includes('bottom:calc(18px + env(safe-area-inset-bottom));left:12px'));assert(h.includes('bottom:calc(72px + env(safe-area-inset-bottom))!important;left:12px'));
const C={console,Math,Date,performance,S:{money:5000,cb:500},A:{},sinView(){},sinG:()=>null,l43Sess:()=>null,esc:s=>s,l15Bet:()=>500,pay:n=>{if(C.S.money<n)return false;C.S.money-=n;return true},M:n=>String(n),log(){},save(){},l22CampRes(){},toast(){},document:{addEventListener(){}},window:{addEventListener(){}},l142Active:f=>!f.dead,l144St:()=>({drv:false}),l183Clear:()=>true,l141Hit:()=>false,l200Walk(n,q,dt,sp){let x=q.x-n.x,y=q.y-n.y,d=Math.hypot(x,y)||1;const step=Math.min(d,sp*dt);n.x+=x/d*step;n.y+=y/d*step;},l205EscortRecruit(n){n.roam=true},L149_PZ:{ox:0,oy:3000}};
vm.createContext(C);vm.runInContext(pool,C);vm.runInContext(map.split('{const old=l141Build')[0],C);
function run(s){return vm.runInContext(s,C)}const rack=run('l208Rack()');
assert.equal(rack.balls.length,10);assert.deepEqual(Array.from(rack.balls,b=>b[0]),[0,1,2,3,4,5,6,7,8,9]);
const samples=[[0,1],[.13,.9],[-.24,.65],[Math.PI,1],[1.5,.8]];
for(const [a,p] of samples){const one=run('l208Solve(l208Rack(),'+a+','+p+')'),two=run('l208Solve(l208Rack(),'+a+','+p+')');assert.equal(JSON.stringify(one),JSON.stringify(two));assert.equal(one.seq,1);assert(one.balls.every(b=>!b[3]||(Number.isFinite(b[1])&&Number.isFinite(b[2])&&b[1]>=11&&b[1]<=989&&b[2]>=11&&b[2]<=489))); }
let s=run('l208Rack()');for(let i=0;i<200;i++){C.state=s;C.a=(i*2.754)%6.28-3.14;C.p=.08+(i%11)*.09;s=run('l208Solve(state,a,p)');assert(s.balls.every(b=>Number.isFinite(b[1])&&Number.isFinite(b[2])));if(s.winner!==null)s=run('l208Rack()')}
const win=run('(()=>{const st=l208Rack();for(let i=1;i<9;i++)st.balls[i][3]=0;st.balls[0]=[0,110,40,1];st.balls[9]=[9,35,13,1];return l208Solve(st,Math.atan2(-27,-75),.65)})()');assert.equal(win.winner,0);
const hit=run('(()=>{const st=l208Rack();st.balls[0]=[0,50,20,1];return l208Solve(st,Math.PI,.5)})()');assert.equal(hit.turn,1);assert.equal(hit.balls[0][3],1);
run('l208New()');assert.equal(C.S.money,4500);run('l208New()');assert.equal(C.S.money,4500);
run('l208Solo().state.winner=0;l208Settle(l208Solo());l208Settle(l208Solo())');assert.equal(C.S.money,5450);
console.log('PASS: 200 simulated shots, deterministic fixed steps, rail limits, cue scratch, legal 9-ball win, stake/payout idempotency');
let pl={x:0,y:0},bad={x:200,y:0,ty:'trafic',T:['',2,0],st:'chase',hp:100},cop={x:10,y:0,ty:'trafic',cop:true,T:['',2,0]},animal={x:5,y:0,ty:'lobo',T:['',2,1]},ally={x:3,y:0,ty:'capanga',ally:true,T:['',2,0]},g={x:-70,y:0,hp:70};
C.pl=pl;C.bad=bad;C.cop=cop;C.animal=animal;C.ally=ally;C.g=g;
assert.equal(run('l208GuardTarget(g,pl,[cop,animal,ally,bad])'),bad);
for(let i=0;i<40;i++)run('l208GuardStep(g,pl,.03,0,false,[cop,bad,animal])');
assert(g.x>=90&&g.x<=130);assert.equal(run('l208ShieldGuard(pl,bad,[g])'),g);g.y=100;assert.equal(run('l208ShieldGuard(pl,bad,[g])'),null);
g.x=60;g.y=0;C.l183Clear=()=>false;assert.equal(run('l208ShieldGuard(pl,bad,[g])'),null);C.l183Clear=()=>true;assert.equal(run('l208ShieldGuard(pl,cop,[g])'),null);assert.equal(run('l208ShieldGuard(pl,animal,[g])'),null);g.noCarro=true;assert.equal(run('l208ShieldGuard(pl,bad,[g])'),null);
assert.equal(run('l208PoolAt(l208PoolSpot())'),true);assert.equal(run('l208PoolAt({x:9999,y:9999})'),false);
console.log('PASS: targeted approach, defense in front, no friendly/animal targeting, wall and vehicle checks, plaza hitbox');
const sql=fs.readFileSync(__dirname+'/../supabase/migrations/20261222_208_sinuca.sql','utf8');assert(sql.includes('for update'));assert(sql.includes('auth.uid()'));assert(sql.includes('enable row level security'));assert(sql.includes('side_no<>(g.state->>'));assert(sql.includes('revoke all on all tables'));assert(sql.includes('count(*)*3'));
console.log('PASS: embedded UI, bottom-left police controls, SQL authenticated turn/sequence, no direct table access');
