import urllib.request, os
from PIL import Image
pairs=[("https://aka.doubaocdn.com/s/1QHnsoeKX1","pet_turtle_card.png"),("https://aka.doubaocdn.com/s/MoesuRaTzV","pet_cotton_card.png")]
tmp=r"D:\g22\_tools\_shopimg_raw"; out=r"D:\g22\_newshop\server\wwwroot\web\webshop\images\itemimg"
os.makedirs(tmp,exist_ok=True)
for url,name in pairs:
    raw=os.path.join(tmp,name); urllib.request.urlretrieve(url,raw)
    im=Image.open(raw).convert("RGB").resize((96,96),Image.LANCZOS)
    dst=os.path.join(out,name); im.save(dst,"PNG"); print(name,os.path.getsize(dst),"B",im.size)