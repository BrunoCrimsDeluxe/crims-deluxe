/* Lote 223: consultas puras de renda. A declaração fica no script principal, antes do primeiro render. */
function l222Dia(){return inc()*DAY/L126_INC}
function l223WithBiz(biz,fn){const saved=S.biz;S.biz=biz;try{return fn()}finally{S.biz=saved}}
function l222BizK(){
 const raw=BIZ.reduce((v,b)=>v+bizInc(b),0);
 if(!(raw>0))return 0;
 const empty=Object.assign({},S.biz);BIZ.forEach(b=>empty[b[0]]=0);
 const net=l222Dia()-l223WithBiz(empty,l222Dia);
 return Number.isFinite(net)?net/raw:0
}
function l223BizNext(k,base=l222Dia()){
 const next=Object.assign({},S.biz,{[k]:(Number(S.biz[k])||0)+1});
 const delta=l223WithBiz(next,l222Dia)-base;
 return Number.isFinite(delta)?delta:0
}
function l223TaxDaily(){
 const gross=l27Gross()*DAY/L126_INC,net=l222Dia(),ir=Math.max(0,gross-net);
 return {gross,net,ir,rate:gross>0?ir/gross*100:0}
}
function l223CdbSimulation(principal,days,rate){return Math.round(principal*Math.pow(1+rate,days))}
