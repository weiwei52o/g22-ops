from PIL import Image, ImageDraw, ImageFont
import os, shutil, re
SRC=r'D:\g22\_tools\_pk_petracedesc.xml'
OUT=r'D:\g22\_tools\_pet663.xml'
IMG=r'D:\MabinogiPotato\data\gfx\image'
WEBDIR=r'D:\g22\_newshop\server\wwwroot\web\updates\data\gfx\image'
PLACE='gui_miniportrait_card_pet_unknown.dds'

# 1) 生成灰色问号占位图标 32x32 DXT1
if not os.path.exists(os.path.join(IMG, PLACE)):
    im=Image.new('RGB',(32,32),(70,70,78))
    d=ImageDraw.Draw(im)
    d.rectangle([0,0,31,31], outline=(140,140,150))
    try:
        f=ImageFont.truetype(r'C:\Windows\Fonts\arialbd.ttf',22)
    except Exception:
        f=ImageFont.load_default()
    d.text((11,4),'?', font=f, fill=(210,210,220))
    im.save(os.path.join(IMG,PLACE), format='DDS', pixel_format='DXT1')
    os.makedirs(WEBDIR, exist_ok=True)
    shutil.copy2(os.path.join(IMG,PLACE), os.path.join(WEBDIR,PLACE))
print(PLACE, os.path.getsize(os.path.join(IMG,PLACE)))

FIX={'490030':'gui_miniportrait_card_pet_penguin.dds','490031':'gui_miniportrait_card_pet_penguin.dds',
     '490032':'gui_miniportrait_card_pet_penguin.dds','490043':'gui_miniportrait_card_pet_penguin.dds',
     '490047':'gui_miniportrait_card_pet_penguin.dds','490279':'gui_miniportrait_card_pet_cat.dds',
     '490280':'gui_miniportrait_card_pet_cat.dds','490326':'gui_miniportrait_card_pet_penguin.dds',
     '490122':'gui_miniportrait_card_pet_bear.dds','193047':'gui_miniportrait_card_pet_sheep.dds',
     '193048':'gui_miniportrait_card_pet_sheep.dds','193049':'gui_miniportrait_card_pet_sheep.dds',
     '490305':'gui_miniportrait_card_pet_whitehorse.dds','490306':'gui_miniportrait_card_pet_whitehorse.dds',
     '491005':'gui_miniportrait_card_pet_whitehorse.dds','490345':'gui_miniportrait_card_pet_490345.dds',
     '490346':'gui_miniportrait_card_pet_490345.dds','490347':'gui_miniportrait_card_pet_490345.dds'}
for i in range(730201,730211):
    FIX[str(i)]='gui_miniportrait_card_partner_female.dds' if i%2==1 else 'gui_miniportrait_card_partner_male.dds'

raw=open(SRC,'rb').read().decode('utf-16')
head, body = raw.split('<PetRaceDesc>',1)
body, tail = body.rsplit('</PetRaceDesc>',1)
blocks=body.split('\t<Pet ')
out=[blocks[0]]
fixed=0; shell=0
for b in blocks[1:]:
    m=re.match(r'ID = "(\d+)" position_index = "(\d+)"', b)
    pid=m.group(1); pos=m.group(2)
    ci=re.search(r'Card_Icon = "([^"]*)"', b)
    path=ci.group(1) if ci else None
    ok = path is not None and os.path.exists(os.path.join(r'D:\MabinogiPotato', path.replace('/',os.sep)))
    if not ok:
        new=FIX.get(pid)
        if new is None:
            new=PLACE; shell+=1
        if path is None:
            b=re.sub(r'(Init_Desc = )', 'Card_Icon = "data/gfx/image/%s" \\1'%new, b, count=1)
        else:
            b=b.replace(path, 'data/gfx/image/'+new, 1)
        fixed+=1
    if 33000<=int(pid)<=33101:
        b=re.sub(r'position_index = "(\d+)"', 'position_index = "%d"'%(9000+int(pid)%1000), b, count=1)
    out.append('\t<Pet '+b)
txt=head+'<PetRaceDesc>'+''.join(out)+'</PetRaceDesc>'+tail
open(OUT,'wb').write(txt.encode('utf-16'))
print('条目', len(out)-1, '补图', fixed, '其中空壳占位', shell, '大小', os.path.getsize(OUT))
