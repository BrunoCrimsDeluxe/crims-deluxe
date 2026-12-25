import sys
f=sys.argv[1];h=open(f,encoding='utf8',newline='').read();nl='\r\n' if '\r\n' in h[:3000] else '\n'
def r(a,b,n=1):
    global h
    a=a.replace('\n',nl);b=b.replace('\n',nl);assert h.count(a)==n,(h.count(a),a[:80]);h=h.replace(a,b)
# 1. Negócios: cartão usa a renda real por dia
r('D=bizDem(),mu=S.mult*(1+.25*S.pres);','D=bizDem(),mu=l222BizK();',2)
# 2. "Renda por dia" mostra o dia inteiro (20 min), não 1/4 dele
r('M(inc())','M(l222Dia())',7)
r('l25Money(Math.round(inc()))','l25Money(Math.round(l222Dia()))')
r('· v221</title>','· v222</title>');r('l214ver=221','l214ver=222',2);r('L43_VER="v221"','L43_VER="v222"')
k=h.index('try{L81_LOG.unshift(["Lote 221"');k=h.index('</script>',k)
h=h[:k]+open(sys.argv[2],encoding='utf8').read().replace('\n',nl)+h[k:]
open(f,'w',encoding='utf8',newline='').write(h)
