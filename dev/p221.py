import sys
f=sys.argv[1];h=open(f,encoding='utf8',newline='').read();nl='\r\n' if '\r\n' in h[:3000] else '\n'
def r(a,b,n=1):
    global h
    a=a.replace('\n',nl);b=b.replace('\n',nl);assert h.count(a)==n,(h.count(a),a[:80]);h=h.replace(a,b)
# 1. negócios: retorno do nível 1 passa de ~1 h para ~7 h de jogo
r('bizBase=function(b){const l=S.biz[b[0]]||0;if(!l)return 0;const L=Math.min(l,20);return b[3]*BIZ_BASE*L*Math.pow(1.12,L)*(1+.03*Math.max(0,l-20))}}',
  'bizBase=function(b){const l=S.biz[b[0]]||0;if(!l)return 0;const L=Math.min(l,20);return b[3]*BIZ_BASE*L*Math.pow(1.12,L)*(1+.03*Math.max(0,l-20))*L221_BIZ}}')
# 2. FII 0,6% -> 0,2% ao dia; CDB 0,25-0,52% -> 0,08-0,18% ao dia
r('const FII_RATE=.006;','const FII_RATE=.002;/* Lote 221: era 0,6% */')
r('L140_CDB={3:.0025,7:.0030,14:.0037,30:.0045,60:.0052}','L140_CDB={3:.0008,7:.0010,14:.0012,30:.0015,60:.0018}')
r('Rendimento de 0,6% por dia de jogo.','Rendimento de 0,2% por dia de jogo.')
r('rendimento diário de 0,6% (base)','rendimento diário de 0,2% (base)')
r('Rendimento de 0,6% por dia. Carência','Rendimento de 0,2% por dia. Carência')
r('h=h.replace(/1,0% do capital investido/g,"0,6% do capital investido").replace(/Rendimento de 1,0% por dia/g,"Rendimento de 0,6% por dia").replace(/rendimento diário de 1,0%/g,"rendimento diário de 0,6%").replace(/<small>1,0% sobre/g,"<small>0,6% sobre")',
  'h=h.replace(/1,0% do capital investido/g,"0,2% do capital investido").replace(/Rendimento de 1,0% por dia/g,"Rendimento de 0,2% por dia").replace(/rendimento diário de 1,0%/g,"rendimento diário de 0,2%").replace(/<small>1,0% sobre/g,"<small>0,2% sobre")')
# 3. História: prêmio fixo menor e sem crescer com o patrimônio
r('let m=base;try{m=Math.max(base,Math.round(nw()*(.005+.001*i)/1000)*1000)}catch(e){}','let m=Math.round(base*L221_HIST/100)*100;')
# 4. bônus de prestígio "Começa com R$ 100 mil" vira R$ 10 mil por prestígio, até 10
r('if(k==="cash")S.money+=100000*Math.max(1,S.pres);','if(k==="cash")S.money+=10000*Math.min(10,Math.max(1,S.pres));')
r('["cash","💵","Começa com R$ 100 mil por prestígio"]','["cash","💵","R$ 10 mil por prestígio (até R$ 100 mil)"]')
# 5. constantes no topo do script principal (antes de serem usadas)
r('const FII_RATE=.002;','const FII_RATE=.002;\nvar L221_BIZ=.15,L221_HIST=.2;')
r('const L85_FERRARI=0.25,L85_WC=0.02;','const L85_FERRARI=0.25,L85_WC=1;')
r('· v220</title>','· v221</title>');r('l214ver=220','l214ver=221',2);r('L43_VER="v220"','L43_VER="v221"')
k=h.index('try{L81_LOG.unshift(["Lote 220"');k=h.index('</script>',k)
h=h[:k]+open(sys.argv[2],encoding='utf8').read().replace('\n',nl)+h[k:]
open(f,'w',encoding='utf8',newline='').write(h)
