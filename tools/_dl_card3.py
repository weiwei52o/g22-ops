import os, urllib.request
from PIL import Image
urls = {
"302":"https://aka.doubaocdn.com/s/ubix7unwDF",
"303":"https://aka.doubaocdn.com/s/Us9HanpneN",
"304":"https://aka.doubaocdn.com/s/XIgjLohmHV",
"305":"https://aka.doubaocdn.com/s/xFZgqWDPIh",
"306":"https://aka.doubaocdn.com/s/gZeiAPB8No",
"307":"https://aka.doubaocdn.com/s/9Z5ggHibHU",
"308":"https://aka.doubaocdn.com/s/W6d4DUnTtP",
"309":"https://aka.doubaocdn.com/s/pEhrQc2bHN",
"310":"https://aka.doubaocdn.com/s/Rt08gSwf4h",
"311":"https://aka.doubaocdn.com/s/TVZLzDf9Yj",
"312":"https://aka.doubaocdn.com/s/ZnIFa6cf47",
"313":"https://aka.doubaocdn.com/s/l4vYhQEDpV",
}
dst = r"D:\g22\_newshop\server\wwwroot\web\webshop\images\itemimg"
raw = r"D:\g22\_tools\_shopimg_raw2"
os.makedirs(raw, exist_ok=True)
for code,u in urls.items():
    rp = os.path.join(raw, code+"_card.png")
    req = urllib.request.Request(u, headers={"User-Agent":"Mozilla/5.0"})
    with urllib.request.urlopen(req, timeout=60) as r, open(rp,"wb") as f:
        f.write(r.read())
    im = Image.open(rp).convert("RGB").resize((96,96), Image.LANCZOS)
    op = os.path.join(dst, "petcard_%s.png" % code)
    im.save(op, "PNG")
    print(code, im.size, os.path.getsize(op), "->", op)