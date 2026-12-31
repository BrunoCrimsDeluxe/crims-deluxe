from pathlib import Path
import sys
p=Path(sys.argv[1] if len(sys.argv)>1 else 'index.html')
s=p.read_text(encoding='utf-8')
def rep(a,b,n=1):
 global s
 assert s.count(a)==n, (a,s.count(a),n)
 s=s.replace(a,b)
rep('function fix(o){\n const d=Object.assign(def(),o||{}),D=def();',Path(__file__).with_name('revenda249.js').read_text()+'\nfunction fix(o){\n const d=l249TagLegacy(Object.assign(def(),o||{})),D=def();')
rep('S.oc.push({n:c.n,p:c.p,dj:null,level:0,lastVipDay:0})','S.oc.push({n:c.n,p:c.p,dj:null,level:0,lastVipDay:0,l249Currency:l249PurchaseCurrency()})')
rep('Math.round(c.p*.65)','l249ClubSale(c)',4)
rep('S.oc.splice(+i,1);l227T("boate__ocSell",S).money+=v','const at=S.oc.indexOf(c);if(at<0)return;S.oc.splice(at,1);l227T("boate__ocSell",S).money+=v')
rep('Math.round((c.p||0)*.65)','l249ClubSale(c)')
rep('l24Sh(l249ClubSale(c))','M(l249ClubSale(c))')
rep('I.market.splice(i,1);p.paid=tot;p.day=S.day;p.list=false','I.market.splice(i,1);p.paid=tot;p.l249Currency=l249PurchaseCurrency();p.day=S.day;p.list=false')
rep('p.paid=tot;p.day=S.day;p.list=!!G.ad.on','p.paid=tot;p.l249Currency="brl";p.day=S.day;p.list=!!G.ad.on')
rep('Math.round(v*(1-IMV_SELL_FEE))','l249ImvSale(p,v)',4) # includes helper; correct its ordinary formula immediately below
rep('function l249ImvSale(p,v){return l249ImvCurrency(p)===\'ccoin\'?10000:l249ImvSale(p,v)}','function l249ImvSale(p,v){return l249ImvCurrency(p)===\'ccoin\'?10000:Math.round(v*(1-IMV_SELL_FEE))}')
rep('por ${M(v)}?\\nCorretagem 6%: você recebe ${M(net)} (${pl>=0?"lucro":"prejuízo"} de ${M(Math.abs(pl))}).','por ${M(net)}?\\n${l249ImvCurrency(p)==="ccoin"?"Compra em CCoin: revenda fixa em reais, sem devolução de CCoin.":"Você recebe "+M(net)+" ("+(pl>=0?"lucro":"prejuízo")+" de "+M(Math.abs(pl))+")."}')
rep('const v=imvValue(p),net=l249ImvSale(p,v),pl=net-(p.paid||v);','const v=imvValue(p),net=l249ImvSale(p,v),vip=l249ImvCurrency(p)==="ccoin",pl=vip?net:net-(p.paid||v);')
rep('por ${M(net)} (${pl>=0?"+":"−"}${M(Math.abs(pl))}).','por ${M(net)}${vip?" · revenda fixa de compra em CCoin":" ("+(pl>=0?"+":"−")+M(Math.abs(pl))+")"}.')
rep('const i=I.owned.findIndex(x=>x.id===id);if(i<0)return;I.owned.splice(i,1)','const i=I.owned.indexOf(p);if(i<0||S.imv!==I)return;I.owned.splice(i,1)')
rep('Se vender hoje: ${pl>=0?"+":"−"}${M(Math.abs(pl))}', 'Se vender hoje: ${M(l249ImvSale(p,v))}${l249ImvCurrency(p)==="ccoin"?" · revenda fixa":""}')
assert s.count('B("Vender","imvSell",p.id,"")')==2
s=s.replace('B("Vender","imvSell",p.id,"")','B("Vender · "+M(l249ImvSale(p,v)),"imvSell",p.id,"")',1)
rep('<span>Se vender hoje</span><b class="${pl>=0?"gd":"bad"}">${pl>=0?"+":"−"}${l33S(Math.abs(pl))}</b>','<span>Se vender hoje${l249ImvCurrency(p)==="ccoin"?" · revenda fixa":""}</span><b>${M(l249ImvSale(p,v))}</b>')
rep('B("Vender","imvSell",p.id,"r")','B("Vender · "+M(l249ImvSale(p,v)),"imvSell",p.id,"r")')
rep('pay=function(cost){if(paid||!Number.isFinite(cost)||cost<0)return 0;paid=l82Pay(cc,what);return paid?1:0};','pay=function(cost){if(paid||!Number.isFinite(cost)||cost<0)return 0;paid=l82Pay(cc,what);return paid?1:0};pay.l249Currency="ccoin";')
rep('v248','v249',3)
rep('l214ver=248','l214ver=249',3)
# Add this release log without replacing historic notes.
mark='\n</script>\n</body></html>'
rep(mark,'\n/* Lote 249: revenda das propriedades adquiridas em CCoin. */\ntry{L81_LOG.unshift(["Lote 249","31/12/2026","Revenda fixa de imóveis VIP","Boates e imóveis adquiridos em CCoin: revenda de R$ 10.000 por unidade, inclusive a liquidação de boates no impeachment. Compras em reais preservam o cálculo anterior. Novas aquisições registram a moeda paga. A carteira oficial de imóveis, comprada em reais, não muda."])}catch(e){}\n'+mark)
p.write_text(s,encoding='utf-8')
