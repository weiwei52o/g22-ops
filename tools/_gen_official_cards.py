import re, os, subprocess
from PIL import Image
x=r"D:\g22\_tools\_extract\petracedesc.xml"
txt=open(x,'rb').read().decode('utf-16')
pets={}
for m in re.finditer(r'<Pet\s+([^>]*?)/>', txt, re.S):
    attrs=dict(re.findall(r'(\w+)\s*=\s*"([^"]*)"', m.group(1)))
    pid=attrs.get('ID',''); ci=(attrs.get('Card_Icon','') or '').strip()
    if pid and ci: pets[pid]=ci
t=open(r"D:\g22\_tools\_q_cls2.txt",encoding="gbk",errors="ignore").read()
rows=[]
for line in t.splitlines():
    p=line.split("|")
    if len(p)==4 and p[0].isdigit(): rows.append(p)
src=r"D:\MabinogiPotato\data\gfx\image"
dst=r"D:\g22\_newshop\server\wwwroot\web\webshop\images\itemimg"
target=set()
for l in open(r"D:\g22\_tools\_todo_p1_13.txt",encoding="utf-8-sig"):
    if l.strip(): target.add(l.split("|")[0])
for c in range(10000270,10000282): target.add(str(c))
files=set(f.lower() for f in os.listdir(src))
done=[]; skip=[]
sql=["SET NOCOUNT ON;"]
for code,name,cls,img in rows:
    if code not in target: continue
    ci=pets.get(cls,"").strip()
    fn=os.path.basename(ci).lower() if ci else ""
    if fn and fn in files:
        real=[f for f in os.listdir(src) if f.lower()==fn][0]
        im=Image.open(os.path.join(src,real)).convert("RGBA")
        bg=Image.new("RGB", im.size, (255,255,255)); bg.paste(im, mask=im.split()[3])
        out="petcard_%s.png"%code
        bg.resize((96,96), Image.LANCZOS).save(os.path.join(dst,out),"PNG")
        sql.append("UPDATE webshop.dbo.Product SET img='%s' WHERE salecode=%s;"%(out,code))
        done.append((code,name,real))
    else:
        skip.append((code,name,cls))
open(r"D:\g22\_tools\_u_card4.sql","w",encoding="utf-16").write("\n".join(sql))
print("转换完成",len(done),"跳过",len(skip))
for s in skip: print("SKIP",s)