from PIL import Image
from collections import Counter
d=r"D:\g22\_newshop\server\wwwroot\web\webshop\images\itemimg\\"
for n in ["petcard_10000008.png","petcard_10000270.png","petcard_10000009.png","petcard_10000108.png"]:
    im=Image.open(d+n).convert("RGBA")
    print(n,im.size,im.mode)
    c=Counter(im.convert("RGB").getdata())
    print("  top6:",[(k,v) for k,v in c.most_common(6)])
    # 采样边框与内部
    px=im.load()
    print("  (2,2)",px[2,2]," (48,2)",px[48,2]," (48,48)",px[48,48]," (0,48)",px[0,48]," (95,48)",px[95,48])
