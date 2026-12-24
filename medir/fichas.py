import io, urllib.request, concurrent.futures as f
from PIL import Image
rows=[l.rstrip("\n").split("\t") for l in open("medir/fichas.txt")]
def m(r):
    try:
        q=urllib.request.Request(f"https://gx-project-imagens.pages.dev/cards/g/{r[1]}.webp",headers={"User-Agent":"duel-project-imagens/1.0"})
        return r,Image.open(io.BytesIO(urllib.request.urlopen(q,timeout=20).read())).size
    except Exception as e: return r,str(e)
with f.ThreadPoolExecutor(8) as p: out=list(p.map(m,rows))
print("TOTAL",len(out))
for r,s in out:
    if isinstance(s,str) or s[0]<800: print("RUIM",r,s)
print("FIM")
