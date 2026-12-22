from PIL import Image
names=["petcard_302.png","petcard_303.png","petcard_304.png","petcard_305.png",
"pet_cotton_card.png","pet_turtle_card.png","whistle_100001361.png","whistle_100001362.png",
"whistle_100001363.png","whistle_100001364.png","whistle_cat.png","whistle_dog.png",
"whistle_farm.png","whistle_human.png","whistle_other.png","whistle_ride.png"]
d=r"D:\g22\_newshop\server\wwwroot\web\webshop\images\itemimg\\"
cell,pad=96,8
cols=4; rows=(len(names)+cols-1)//cols
sheet=Image.new("RGB",(cols*(cell+pad)+pad,rows*(cell+pad)+pad),(32,32,40))
for i,n in enumerate(names):
    im=Image.open(d+n).convert("RGB").resize((cell,cell),Image.LANCZOS)
    sheet.paste(im,(pad+(i%cols)*(cell+pad),pad+(i//cols)*(cell+pad)))
sheet.save(r"D:\g22\_audit\商城补图16张_20261202.png","PNG")
print("ok")
