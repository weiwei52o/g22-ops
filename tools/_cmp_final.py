from PIL import Image
d=r"D:\g22\_newshop\server\wwwroot\web\webshop\images\itemimg\\"
names=["petcard_10000008.png","petcard_10000009.png","petcard_302.png","petcard_303.png","petcard_304.png","petcard_305.png","pet_turtle_card.png","pet_cotton_card.png","whistle_ride.png","whistle_farm.png","whistle_dog.png","whistle_cat.png"]
cell,pad=120,8; cols=6; rows=2
sheet=Image.new("RGB",(cols*(cell+pad)+pad,rows*(cell+pad)+pad),(28,28,34))
for i,n in enumerate(names):
    im=Image.open(d+n).convert("RGB").resize((cell,cell),Image.NEAREST)
    sheet.paste(im,(pad+(i%cols)*(cell+pad),pad+(i//cols)*(cell+pad)))
sheet.save(r"D:\g22\_audit\商城补图_风格核对_20261202.png","PNG")
print("ok")
