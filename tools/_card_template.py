from PIL import Image
from collections import Counter
import os
d=r"D:\g22\_newshop\server\wwwroot\web\webshop\images\itemimg\\"
SKIP={"petcard_10000270.png","petcard_10000271.png","petcard_10000272.png","petcard_10000273.png",
"petcard_302.png","petcard_303.png","petcard_304.png","petcard_305.png","pet_cotton_card.png","pet_turtle_card.png"}
names=[f for f in os.listdir(d) if f.startswith("petcard_1000") and f not in SKIP]
print("样本卡",len(names))
ims=[Image.open(d+n).convert("RGB") for n in names[:80]]
W,H=96,96
tmpl=Image.new("RGB",(W,H)); tp=tmpl.load()
stable=0
for y in range(H):
    for x in range(W):
        c=Counter(im.getpixel((x,y)) for im in ims)
        col,cnt=c.most_common(1)[0]
        tp[x,y]=col
        if cnt>=len(ims)*0.9: stable+=1
print("稳定像素(边框/背景)",stable,"/",W*H)
tmpl.save(r"D:\g22\_audit\_card_template.png","PNG")
# 取边界5px内的最亮色作为背景色
bg=Counter(tmpl.getpixel((x,y)) for x in range(6,W-6) for y in range(6,H-6)).most_common(3)
print("内部主色",bg)
