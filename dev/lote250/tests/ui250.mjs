import {JSDOM} from 'jsdom';
import fs from 'node:fs';
import assert from 'node:assert/strict';
const html=fs.readFileSync(new URL('../../../sentinel.html',import.meta.url),'utf8');
const key='crims3_cloud_sess',userId='bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb';
const alert={id:1,user_id:userId,slot:1,kind:'critical',severity:'high',status:'pending',period_start:'2027-01-01T00:00:00Z',period_end:'2027-01-01T01:00:00Z',evidence:{nick:'<img src=x onerror=alert(1)>',max_liquid_jump:'12345678.90'}};
const wait=()=>new Promise(r=>setTimeout(r,200));
function page(admin=true,active=true){
 let calls=[],requests=[], current={...alert};
 const dom=new JSDOM(html,{url:'https://example.test/sentinel.html',runScripts:'dangerously',pretendToBeVisual:true,beforeParse(w){
  if(active)w.localStorage.setItem(key,JSON.stringify({uid:'admin',at:'mock',exp:Date.now()+60000}));
  w.confirm=()=>true;
  w.fetch=async(url,opts)=>{
    calls.push(url);const path=url.split('/rest/v1/')[1];
    if(path==='rpc/is_adm')return {ok:true,json:async()=>admin};
    if(path==='rpc/sentinel250_decide'){requests.push(JSON.parse(opts.body));current.status=requests.at(-1).p_decision;return {ok:true,json:async()=>true}}
    if(path.startsWith('sentinel250_alerts'))return {ok:true,json:async()=>current.status==='pending'?[current]:[]};
    if(path.startsWith('sentinel250_runs')||path.startsWith('sentinel250_decisions'))return {ok:true,json:async()=>[]};
    throw Error('unexpected request');
  }
 }});
 return {dom,calls,requests};
}
let x=page(false);await wait();assert.equal(x.dom.window.document.querySelector('#panel').hidden,true);assert.equal(x.calls.length,1);x.dom.window.close();
x=page(true,false);await wait();assert.equal(x.calls.length,0);x.dom.window.close();
x=page();await wait();const doc=x.dom.window.document;
assert.equal(doc.querySelector('#panel').hidden,false);
assert.ok(doc.querySelector('h3').textContent.includes('<img'));
assert.equal(doc.querySelector('article img'),null,'untrusted nick rendered as text');
assert.ok(doc.querySelector('article').textContent.includes('12.345.678,90'));
const form=doc.querySelector('form'),select=form.querySelector('select');
select.value='block_requested';select.dispatchEvent(new x.dom.window.Event('change'));form.querySelector('textarea').value='Conferir manualmente';
form.dispatchEvent(new x.dom.window.Event('submit',{cancelable:true}));await wait();assert.equal(x.requests.length,0);
form.querySelector('input').value='SOLICITAR BLOQUEIO';
form.dispatchEvent(new x.dom.window.Event('submit',{cancelable:true}));await wait();assert.equal(x.requests.length,1);
assert.equal(x.requests[0].p_decision,'block_requested');assert.equal(x.requests[0].p_confirmation,'SOLICITAR BLOQUEIO');
x.dom.window.localStorage.removeItem(key);x.dom.window.dispatchEvent(new x.dom.window.StorageEvent('storage',{key}));await wait();assert.equal(doc.querySelector('#panel').hidden,true);assert.equal(doc.querySelector('#cards').children.length,0);
x.dom.window.close();console.log('PASS: DOM mock; access gate, XSS-safe nickname, manual confirmation, session cleanup.');
