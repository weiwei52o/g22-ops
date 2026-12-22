import os, urllib.request
from PIL import Image
uris={"10000011":"https://aka.doubaocdn.com/s/AEn78QMjBg","10000012":"https://aka.doubaocdn.com/s/pG7XsdOEsx","10000269":"https://aka.doubaocdn.com/s/eMTVpEWcTY"}
dst=r"D:\g22\_newshop\server\wwwroot\web\webshop\images\itemimg"
raw=r"D:\g22\_tools\_shopimg_raw2"
sql=["SET NOCOUNT ON;"]
for code,u in uris.items():
    rp=os.path.join(raw,"%s_partner.png"%code)
    req=urllib.request.Request(u,headers={"User-Agent":"Mozilla/5.0"})
    with urllib.request.urlopen(req,timeout=60) as r, open(rp,"wb") as f: f.write(r.read())
    im=Image.open(rp).convert("RGB").resize((96,96),Image.LANCZOS)
    out="petcard_%s.png"%code
    im.save(os.path.join(dst,out),"PNG")
    sql.append("UPDATE webshop.dbo.Product SET img='%s' WHERE salecode=%s;"%(out,code))
    print(code,out,os.path.getsize(os.path.join(dst,out)))
open(r"D:\g22\_tools\_u_card5.sql","w",encoding="utf-16").write("\n".join(sql))