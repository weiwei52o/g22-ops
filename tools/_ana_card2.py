from PIL import Image
import os
d = r"D:\g22\_tools\_petcard_png"
im = Image.open(os.path.join(d,"gui_miniportrait_card_pet_bear.png")).convert("RGB")
w,h = im.size
px = im.load()
target = (107,109,148)
def near(c,t,tol=18):
    return all(abs(c[i]-t[i])<=tol for i in range(3))
xs=[];ys=[]
for y in range(h):
    for x in range(w):
        if near(px[x,y],target): xs.append(x); ys.append(y)
print("蓝紫内芯 bbox", min(xs), min(ys), max(xs), max(ys), "像素数", len(xs))
# 白色剪影 bbox （在内芯范围内）
xs2=[];ys2=[]
for y in range(min(ys),max(ys)+1):
    for x in range(min(xs),max(xs)+1):
        c=px[x,y]
        if c[0]>235 and c[1]>235 and c[2]>235: xs2.append(x); ys2.append(y)
print("白色剪影 bbox", min(xs2), min(ys2), max(xs2), max(ys2), "像素数", len(xs2))
# 每行内芯范围（看形状）
for y in range(min(ys), max(ys)+1, 4):
    row=[x for x in range(w) if near(px[x,y],target) or (px[x,y][0]>235 and px[x,y][1]>235 and px[x,y][2]>235 and min(xs)<=x<=max(xs))]
    if row: print(" y",y,"x",min(row),max(row))