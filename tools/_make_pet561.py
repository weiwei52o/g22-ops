import re, os
SRC=r'D:\g22\_tools\_pk_petracedesc.xml'
OUT=r'D:\g22\_tools\_pet561.xml'
raw=open(SRC,'rb').read().decode('utf-16')
head, body = raw.split('<PetRaceDesc>',1)
body, tail = body.rsplit('</PetRaceDesc>',1)
blocks=body.split('\t<Pet ')
print('blocks', len(blocks)-1)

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
DROP=set(str(x) for x in range(33000,33102))
IMG=r'D:\MabinogiPotato\data\gfx\image'
have={f.lower() for f in os.listdir(IMG)}

out=[blocks[0]]
kept=0; dropped=0; fixed=0; still=[]
for b in blocks[1:]:
    m=re.match(r'ID = "(\d+)"', b)
    pid=m.group(1) if m else '?'
    if pid in DROP:
        dropped+=1; continue
    kept+=1
    ci=re.search(r'Card_Icon = "([^"]*)"', b)
    path=ci.group(1) if ci else None
    need=None
    if path is None:
        need='MISSING'
    else:
        if not os.path.exists(os.path.join(r'D:\MabinogiPotato', path.replace('/',os.sep))):
            need='NOFILE'
    if need:
        new=FIX.get(pid)
        if new is None:
            # GGUI_ 笔误
            if path and path.lower().startswith('data/gfx/image/ggui_'):
                cand='gui_'+path.split('/')[-1][5:]
                if cand.lower() in have:
                    new=cand
        if new is None:
            still.append((pid,path)); 
        else:
            if path is None:
                b=re.sub(r'(Init_Desc = )', 'Card_Icon = "data/gfx/image/%s" \\1'%new, b, count=1)
            else:
                b=b.replace(path, 'data/gfx/image/'+new,1)
            fixed+=1
    out.append('\t<Pet '+b)
txt=head+'<PetRaceDesc>'+''.join(out)+'</PetRaceDesc>'+tail
open(OUT,'wb').write(txt.encode('utf-16'))
print('保留', kept, '删除', dropped, '修图标', fixed, '仍缺', still)
print('写入', OUT, os.path.getsize(OUT))

