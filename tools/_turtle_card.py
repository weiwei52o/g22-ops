from PIL import Image, ImageDraw
BLUE=(105,108,148); W=96
im=Image.new("RGB",(W,W),BLUE); dr=ImageDraw.Draw(im); WH=(255,255,255)
# 龟壳
dr.ellipse([14,28,66,76],fill=WH)
# 头
dr.ellipse([64,38,86,56],fill=WH)
# 四足
dr.rectangle([20,74,30,84],fill=WH); dr.rectangle([50,74,60,84],fill=WH)
dr.rectangle([20,20,30,30],fill=WH); dr.rectangle([50,20,60,30],fill=WH)
# 尾巴
dr.polygon([(14,50),(6,54),(14,58)],fill=WH)
# 壳纹（用底色抠出格纹）
for x in range(20,62,12):
    dr.line([(x,30),(x,74)],fill=BLUE,width=2)
dr.line([(16,48),(64,48)],fill=BLUE,width=2)
dr.ellipse([66,42,72,46],fill=BLUE)  # 眼睛
im.save(r"D:\g22\_newshop\server\wwwroot\web\webshop\images\itemimg\pet_turtle_card.png","PNG")
print("ok")
