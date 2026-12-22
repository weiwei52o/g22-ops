from PIL import Image, ImageChops
import os
d = r"D:\g22\_tools\_petcard_png"
names = ["gui_miniportrait_card_pet_bear.png","gui_miniportrait_card_pet_crab.png","gui_miniportrait_card_pet_cat.png","gui_miniportrait_card_pet_owl.png"]
ims = [Image.open(os.path.join(d,n)).convert("RGB") for n in names]
base = ims[0]
for n,im in zip(names, ims):
    diff = ImageChops.difference(base, im).convert("L")
    bbox = diff.getbbox()
    print(n, "差异区域", bbox)
im = base
print("尺寸", im.size)
# 采样中心与边缘颜色
px = im.load()
print("角落", px[0,0], "边框内", px[12,12], "中心", px[48,48])
# 输出中心区域(24..72)的颜色直方图前5
from collections import Counter
c = Counter()
for y in range(20,76):
    for x in range(20,76):
        c[px[x,y]] += 1
print("中心20-76 主色:", c.most_common(6))