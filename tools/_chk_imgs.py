from PIL import Image
import os
d=r"D:\g22\_newshop\server\wwwroot\web\webshop\images\itemimg"
rows=[l.strip() for l in open(r"D:\g22\_tools\_todo_p1_13.txt",encoding="utf-8-sig") if l.strip()]
bad=[]
sizes={}
for r in rows:
    code,name,img=r.split("|")
    p=os.path.join(d,img)
    if not os.path.exists(p):
        bad.append(("MISSING",code,name,img)); continue
    im=Image.open(p).convert("RGB")
    sizes[im.size]=sizes.get(im.size,0)+1
    px=im.load(); w,h=im.size
    corners=[px[0,0],px[w-1,0],px[0,h-1],px[w-1,h-1]]
    if min(min(c) for c in corners)<200:
        bad.append(("BG",code,name,img,str(corners)))
print("尺寸分布:",sizes)
print("异常数:",len(bad))
for b in bad[:20]: print(b)