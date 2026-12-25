const acorn=require('acorn'),walk=require('acorn-walk'),fs=require('fs');
exports.scan=function(code){
 const ast=acorn.parse(code,{ecmaVersion:'latest',sourceType:'script'});const out=[];
 const mem=n=>n.type==='MemberExpression'?(n.property.name||n.property.value||''):n.type==='Identifier'?n.name:'';
 function nm(anc){for(let i=anc.length-1;i>=0;i--){const n=anc[i];if(!/Function/.test(n.type))continue;
   if(n.id)return n.id.name;const p=anc[i-1];if(!p)continue;
   if(p.type==='Property'||p.type==='MethodDefinition'){const k=p.key.name||String(p.key.value);if(k.length>1&&!['acc','run','fn','rej'].includes(k))return k;continue}
   if(p.type==='AssignmentExpression'){const k=mem(p.left);if(k&&k!=='fin')return k;continue}
   if(p.type==='VariableDeclarator'&&p.id.name&&!['fin','sc','close','rel','v','acc'].includes(p.id.name))return p.id.name;
   if(p.type==='CallExpression'&&i>=2){for(let j=i-2;j>=0&&j>i-4;j--){const q=anc[j];if(q&&q.type==='AssignmentExpression'){const k=mem(q.left);if(k)return k}}}
 }return 'topo'}
 walk.ancestor(ast,{
  AssignmentExpression(n,anc){const l=n.left;if(l.type==='MemberExpression'&&!l.computed&&l.object.type==='Identifier'&&l.object.name==='S'&&['money','bank','loan'].includes(l.property.name))out.push({p:l.object.start,e:l.object.end,k:l.property.name+n.operator,n:nm(anc.slice(0,-1))})},
  CallExpression(n,anc){const c=n.callee;if(c.type==='Identifier'&&['pay','l214BankAccrue','l214CCAdj','l82Pay','l214Debit','l24Pay','l214Move'].includes(c.name))out.push({p:c.start,e:c.end,k:c.name,n:nm(anc.slice(0,-1))})}
 });return out.sort((a,b)=>a.p-b.p)};
if(require.main===module){const h=fs.readFileSync(process.argv[2],'utf8');const all=[];
 for(const m of h.matchAll(/<script([^>]*)>([\s\S]*?)<\/script>/g)){const st=m.index+m[0].indexOf('>')+1;if(m[2].length<1000)continue;
  for(const s of exports.scan(m[2]))all.push({...s,p:s.p+st,e:s.e+st})}
 fs.writeFileSync('sites.json',JSON.stringify(all));
 const g={};all.forEach(s=>{(g[s.n]??={});g[s.n][s.k]=(g[s.n][s.k]||0)+1});
 console.log(all.length,Object.keys(g).length);console.log(Object.keys(g).join(' '))}
