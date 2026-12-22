from PIL import Image
d=r"D:\g22\_newshop\server\wwwroot\web\webshop\images\itemimg\\"
names=["petcard_10000008.png","petcard_10000009.png","petcard_10000270.png","pet_turtle_card.png"]
cell=192
sheet=Image.new("RGB",(cell*4+20,cell+20),(20,20,26))
for i,n in enumerate(names):
    im=Image.open(d+n).convert("RGB").resize((cell,cell),Image.NEAREST)
    sheet.paste(im,(10+i*cell,10))
sheet.save(r"D:\g22\_audit\_cmp4.png","PNG")
print("ok")
