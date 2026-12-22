from PIL import Image
SRC=r"D:\MabinogiPotato\data\gfx\image\GUI_miniportrait_card_pet_crab.dds"
DST=r"D:\g22\_newshop\server\wwwroot\web\webshop\images\itemimg\pet_turtle_card.png"
im=Image.open(SRC).convert("RGBA")
bg=Image.new("RGB",im.size,(255,255,255)); bg.paste(im,mask=im.split()[3])
bg.resize((96,96),Image.LANCZOS).save(DST,"PNG")
print("ok",Image.open(SRC).size)
