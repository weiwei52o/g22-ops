from PIL import Image
import os
p=r"D:\g22\_newshop\server\wwwroot\web\webshop\images\itemimg\pet_turtle_card.png"
im=Image.open(p).convert("RGB"); px=im.load(); w,h=im.size
print("尺寸",im.size)
print("对角线采样:")
for i in range(0,48,3):
    print(" ",i,px[i,i])
print("行48前20列:", [px[x,48] for x in range(0,20)])
print("行48中间:", [px[x,48] for x in range(40,56)])
print("行5:", [px[x,5] for x in range(0,96,8)])