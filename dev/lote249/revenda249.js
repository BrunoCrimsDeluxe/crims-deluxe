/* Lote 249: a moeda da aquisição é persistida; valor de mercado não é valor de revenda VIP. */
function l249ClubCurrency(c){return c.l249Currency==='ccoin'||c.l249Currency==='brl'?c.l249Currency:(Number(c.p)>=10000000?'ccoin':'brl')}
function l249ImvCurrency(p){return p.l249Currency==='ccoin'||p.l249Currency==='brl'?p.l249Currency:(Number(p.paid)>10000000?'ccoin':'brl')}
function l249ClubSale(c){return l249ClubCurrency(c)==='ccoin'?10000:Math.round((Number(c.p)||0)*.65)}
function l249ImvSale(p,v){return l249ImvCurrency(p)==='ccoin'?10000:Math.round(v*(1-IMV_SELL_FEE))}
function l249PurchaseCurrency(){return pay.l249Currency==='ccoin'?'ccoin':'brl'}
function l249TagLegacy(d){
 for(const c of Array.isArray(d.oc)?d.oc:[])if(c&&typeof c==='object')c.l249Currency=l249ClubCurrency(c);
 for(const p of Array.isArray(d.imv?.owned)?d.imv.owned:[])if(p&&typeof p==='object')p.l249Currency=l249ImvCurrency(p);
 return d;
}
