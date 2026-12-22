from PIL import Image, ImageDraw
from collections import Counter
d=r"D:\g22\_newshop\server\wwwroot\web\webshop\images\itemimg\\"
W=H=96
base=Image.open(d+"petcard_10000008.png").convert("RGB"); bp=base.load()
dog=Image.open(d+"petcard_10000009.png").convert("RGB")
c=Counter(dog.getpixel((x,y)) for x in range(20,76) for y in range(20,76) if sum(dog.getpixel((x,y)))<420)
SIL=c.most_common(1)[0][0]
blank=Image.new("RGB",(W,H),(255,255,255)); bp2=blank.load()
for y in range(H):
    for x in range(W):
        if min(x,y,W-1-x,H-1-y)<11: bp2[x,y]=bp[x,y]

def figure_mask(path,size=64):
    """白剪影→alpha（亮=实体）"""
    im=Image.open(path).convert("RGBA")
    bg=Image.new("RGB",im.size,(255,255,255)); bg.paste(im,mask=im.split()[3])
    px=bg.load(); w,h=bg.size
    mask=Image.new("L",(w,h),0); mp=mask.load(); xs=[];ys=[]
    for y in range(h):
        for x in range(w):
            r,g,b=px[x,y]; v=(r+g+b)/3.0
            a=int(max(0,min(255,(v-150)/60.0*255)))
            if a>110: mp[x,y]=255; xs.append(x); ys.append(y)
    if xs:
        x0,x1,y0,y1=min(xs),max(xs),min(ys),max(ys)
        side=max(x1-x0,y1-y0)+6; cx,cy=(x0+x1)//2,(y0+y1)//2
        mask=mask.crop((max(0,cx-side//2),max(0,cy-side//2),min(w,cx+side//2),min(h,cy+side//2)))
    return mask.resize((size,size),Image.NEAREST)

def render(mask,out,dy=2):
    card=blank.copy(); m=mask.load(); cp=card.load()
    ox=(W-mask.size[0])//2; oy=(H-mask.size[1])//2+dy
    for y in range(mask.size[1]):
        for x in range(mask.size[0]):
            if m[x,y]>128: cp[ox+x,oy+y]=SIL
    card.save(d+out,"PNG"); print("写",out)

for src,dst in [("petcard_10000270.png","petcard_302.png"),("petcard_10000271.png","petcard_303.png"),
                ("petcard_10000272.png","petcard_304.png"),("petcard_10000273.png","petcard_305.png")]:
    render(figure_mask(d+src),dst)

tk=Image.new("L",(64,64),0); dr=ImageDraw.Draw(tk)
dr.ellipse([6,18,46,52],fill=255)             # 壳
dr.rectangle([44,26,52,36],fill=255)          # 颈
dr.ellipse([48,20,62,36],fill=255)            # 头
dr.rectangle([10,50,19,60],fill=255); dr.rectangle([32,50,41,60],fill=255)
dr.rectangle([10,10,19,20],fill=255);  dr.rectangle([32,10,41,20],fill=255)
dr.polygon([(6,32),(0,36),(6,40)],fill=255)   # 尾
for x in range(12,44,9): dr.line([(x,20),(x,50)],fill=0,width=2)
dr.line([(8,35),(44,35)],fill=0,width=2)
dr.ellipse([53,24,57,28],fill=0)              # 眼
render(tk,"pet_turtle_card.png",dy=0)
