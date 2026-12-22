import urllib.request, os
from PIL import Image
pairs = [
 ("https://aka.doubaocdn.com/s/Kxy5OGWNnk","whistle.jpg"),
 ("https://aka.doubaocdn.com/s/ebdim1moFO","identify.jpg"),
 ("https://aka.doubaocdn.com/s/eYN8dTTv9U","reformstone.jpg"),
 ("https://aka.doubaocdn.com/s/Bx58P8eT2M","carkey.jpg"),
 ("https://aka.doubaocdn.com/s/n8vZrGfMvk","seal.jpg"),
 ("https://aka.doubaocdn.com/s/qjQMoKUHXt","beauty.jpg"),
 ("https://aka.doubaocdn.com/s/5chOyy2mM6","pet_cotton.jpg"),
 ("https://aka.doubaocdn.com/s/uUIoGIC3bG","pet_turtle.jpg"),
]
tmp = r"D:\g22\_tools\_shopimg_raw"
out = r"D:\g22\_newshop\server\wwwroot\web\webshop\images\itemimg"
os.makedirs(tmp, exist_ok=True)
for url, name in pairs:
    raw = os.path.join(tmp, name)
    urllib.request.urlretrieve(url, raw)
    im = Image.open(raw).convert("RGB").resize((142,142), Image.LANCZOS)
    dst = os.path.join(out, name)
    im.save(dst, "JPEG", quality=92)
    print(name, os.path.getsize(dst), "B")