from PIL import Image
import os, shutil
TASKS=[('partner_card_female','gui_miniportrait_card_partner_female.dds'),
       ('partner_card_male','gui_miniportrait_card_partner_male.dds')]
SRCDIR=r'D:\MabinogiPotato\data\material\etc\pet_card'
DSTDIR=r'D:\MabinogiPotato\data\gfx\image'
WEBDIR=r'D:\g22\_newshop\server\wwwroot\web\updates\data\gfx\image'
for name,out in TASKS:
    im=Image.open(os.path.join(SRCDIR,name+'.dds')).convert('RGBA')
    w,h=im.size
    box=(int(w*0.12), int(h*0.08), int(w*0.88), int(h*0.75))
    im=im.crop(box)
    # 白色背景转成浅米底，避免全透明
    bg=Image.new('RGBA', im.size, (255,255,255,255)); bg.alpha_composite(im)
    small=bg.convert('RGB').resize((32,32), Image.LANCZOS)
    dst=os.path.join(DSTDIR,out)
    small.save(dst, format='DDS', pixel_format='DXT1')
    os.makedirs(WEBDIR, exist_ok=True)
    shutil.copy2(dst, os.path.join(WEBDIR,out))
    print(out, os.path.getsize(dst))
small.resize((256,256)).save(r'D:\g22\_tools\_partner_icon_preview.png')
