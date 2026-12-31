from pathlib import Path
import re
source=Path('lote247/dossie/index.html')
s=source.read_text()
def once(a,b):
    global s
    assert s.count(a)==1, (a[:80],s.count(a))
    s=s.replace(a,b,1)
# Keep all history and official APIs, but do not register the verified panels in these three views.
once('const L233_VIEWS=["neg","brw","job","cas","sys"];','const L233_VIEWS=["cas","sys"];')
once('for(const [view,card] of [["neg",l233BizCard],["brw",l233FactoryCard],["job",l233JobCard],["cas",l233DartCard]]){','for(const [view,card] of [["cas",l233DartCard]]){')
start='for(const [view,card] of [["neg",l233BizCard],["brw",l233FactoryCard]]){'
end='try{L81_LOG.unshift(["Lote 235"'
i=s.index(start);j=s.index(end,i)
s=s[:i]+'// Lote 248: a apresentação clássica não recebe o cartão industrial ou comercial verificado.\n'+s[j:]
start='if(typeof VW!=="undefined"){\n if(typeof VW.job==='
i=s.index(start);j=s.index('if(typeof l27TaxCard',i)
s=s[:i]+'// Lote 248: não acrescentar cartões de expedientes ou negócios verificados.\n'+s[j:]
once('setInterval(()=>{if(!l238Online()||document.hidden)return;if(typeof V!=="undefined"&&(V==="job"||V==="neg")){try{R(1)}catch(e){}}},1000);','// Lote 248: o relógio clássico de trabalho e negócios já atualiza a interface.')
once('8 negócios, 6 linhas industriais, 11 produtos, 2 profissões iniciais e dardos. Os demais pagamentos não comprovados continuam bloqueados.','Histórico de operações oficiais e dardos. Negócios, indústria e trabalho usam os cartões clássicos.')
# Version only. Previous changelog records preserved.
s=s.replace('v247','v248').replace('l214ver=247','l214ver=248')
# Correct canonical final assignments after all historical overlays.
patch='''/* ===== Lote 248 · cartões clássicos de Negócios, Indústria e Trabalho ===== */
for(const id of ["neg","brw","job"]){
  if(typeof L247_BASE_VW[id]==="function")VW[id]=L247_BASE_VW[id];
}
try{L81_LOG.unshift(["Lote 248","31/12/2026","Cartões clássicos","Retirados os painéis Economia verificada de Negócios, Indústria e Expedientes. Permanecem as mecânicas e os cartões clássicos; registros no servidor e demais painéis preservados."])}catch(e){}
'''
pos=s.rfind('</script>')
assert pos>0
s=s[:pos]+'\n'+patch+'\n'+s[pos:]
Path('lote248/dev/index.html').write_text(s)
Path('lote248/dev/classic248.js').write_text(patch)
scripts=re.findall(r'<script(?:\s[^>]*)?>([\s\S]*?)</script\s*>',s,re.I)
assert len(scripts)==10
for i,x in enumerate(scripts):Path(f'lote248/tests/script_{i:02}.js').write_text(x)
print(len(s.encode()),len(scripts))
