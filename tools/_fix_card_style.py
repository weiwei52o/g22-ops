from PIL import Image, ImageDraw, ImageFilter
from collections import Counter
d=r"D:\g22\_newshop\server\wwwroot\web\webshop\images\itemimg\\"
W=H=96
base=Image.open(d+"petcard_10000008.png").convert("RGB")
bp=base.load()
# 剪影主色：取狗卡中部暗像素众数
dog=Image.open(d+"petcard_10000009.png").convert("RGB")
c=Counter(dog.getpixel((x,y)) for x in range(20,76) for y in range(20,76) if sum(dog.getpixel((x,y)))<420)
SIL=c.most_common(1)[0][0]
print("剪影色",SIL)
# 干净底板：边缘 11px 内保留原框，其余填白
blank=Image.new("RGB",(W,H),(255,255,255)); bp2=blank.load()
for y in range(H):
    for x in range(W):
        dd=min(x,y,W-1-x,H-1-y)
        if dd<11: bp2[x,y]=bp[x,y]

def partner_sil(path,size=64):
    im=Image.open(path).convert("RGBA")
    bg=Image.new("RGB",im.size,(255,255,255)); bg.paste(im,mask=im.split()[3])
    px=bg.load(); w,h=bg.size
    mask=Image.new("L",(w,h),0); mp=mask.load()
    xs=[];ys=[]
    for y in range(h):
        for x in range(w):
            r,g,b=px[x,y]; a=255-(r+g+b)/3.0
            if a>40: mp[x,y]=255; xs.append(x); ys.append(y)
    if xs:
        x0,x1,y0,y1=min(xs),max(xs),min(ys),max(ys)
        side=max(x1-x0,y1-y0)+4; cx,cy=(x0+x1)//2,(y0+y1)//2
        mask=mask.crop((max(0,cx-side//2),max(0,cy-side//2),min(w,cx+side//2),min(h,cy+side//2)))
    return mask.resize((size,size),Image.NEAREST)

def render(mask,out):
    card=blank.copy(); m=mask.load(); cp=card.load()
    ox=(W-mask.size[0])//2; oy=(H-mask.size[1])//2+2
    for y in range(mask.size[1]):
        for x in range(mask.size[0]):
            if m[x,y]>128: cp[ox+x,oy+y]=SIL
    card.save(d+out,"PNG"); print("写",out)

pairs=[("petcard_10000270.png","petcard_302.png"),("petcard_10000271.png","petcard_303.png"),
       ("petcard_10000272.png","petcard_304.png"),("petcard_10000273.png","petcard_305.png")]
for src,dst in pairs:
    render(partner_sil(d+src),dst)

# 乌龟：紫色剪影，同风格
tk=Image.new("L",(64,64),0); dr=ImageDraw.Draw(tk)
dr.ellipse([4,16,42,52],fill=255)          # 壳
dr.ellipse([40,24,58,38],fill=255)         # 头
dr.rectangle([9,50,17,60],fill=255); dr.rectangle([30,50,38,60],fill=255)
dr.rectangle([9,8,17,18],fill=255);  dr.rectangle([30,8,38,18],fill=255)
dr.polygon([(4,34),(0,38),(4,42)],fill=255) # 尾
# 壳纹镂空（模拟像素风）
for x in range(10,40,8): dr.line([(x,18),(x,50)],fill=0,width=2)
dr.line([(6,34),(40,34)],fill=0,width=2)
dr.ellipse([44,28,49,32],fill=0)            # 眼
render(tk,"pet_turtle_card.png")
