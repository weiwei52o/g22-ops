# -*- coding: utf-8 -*-
import re, io, os, shutil, hashlib, datetime
SRC=r'D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml'
TS=datetime.datetime.now().strftime('%Y%m%d_%H%M%S')
BAK=SRC.replace('.xml', '.xml.bak_%s'%TS)
raw=open(SRC,'rb').read()
text=raw.decode('utf-16')  # keeps BOM as \ufeff at start
# 1) 待下架（全部为玩家未拥有的道具/期限/支援/伙伴）
DROP=['490246','490247','490248','490249','490281','490319','490320','490321','490322','490323','490352','490362',
      '490273','490274','490275',
      '490004','490005','490008','490009',
      '490018','490056','490087','490088','490095','490111','490200','490214','490266',
      '730203','730204','730205']
# 2) 图标修正
FIX={
 '490030':'data/gfx/image/gui_miniportrait_card_pet_penguin.dds',
 '490031':'data/gfx/image/gui_miniportrait_card_pet_penguin.dds',
 '490032':'data/gfx/image/gui_miniportrait_card_pet_penguin.dds',
 '490043':'data/gfx/image/gui_miniportrait_card_pet_penguin.dds',
 '490047':'data/gfx/image/gui_miniportrait_card_pet_penguin.dds',
 '490279':'data/gfx/image/gui_miniportrait_card_pet_cat.dds',
 '490280':'data/gfx/image/gui_miniportrait_card_pet_cat.dds',
 '490326':'data/gfx/image/gui_miniportrait_card_pet_penguin.dds',
 '490122':'data/gfx/image/gui_miniportrait_card_pet_bear.dds',
 '193047':'data/gfx/image/gui_miniportrait_card_pet_sheep.dds',
 '193048':'data/gfx/image/gui_miniportrait_card_pet_sheep.dds',
 '193049':'data/gfx/image/gui_miniportrait_card_pet_sheep.dds',
 '490305':'data/gfx/image/gui_miniportrait_card_pet_whitehorse.dds',
 '490306':'data/gfx/image/gui_miniportrait_card_pet_whitehorse.dds',
 '491005':'data/gfx/image/gui_miniportrait_card_pet_whitehorse.dds',
 '490345':'data/gfx/image/gui_miniportrait_card_pet_490345.dds',
 '490346':'data/gfx/image/gui_miniportrait_card_pet_490345.dds',
 '490347':'data/gfx/image/gui_miniportrait_card_pet_490345.dds',
}
lines=text.split('\n')
out=[]; dropped=[]; fixed=[]
entry_re=re.compile(r'^\s*<Pet\s.*/>\s*$')
for ln in lines:
    if entry_re.match(ln):
        m=re.search(r'ID\s*=\s*"(\d+)"', ln)
        pid=m.group(1) if m else None
        if pid in DROP:
            dropped.append(pid); continue
        if pid in FIX:
            new=re.sub(r'Card_Icon\s*=\s*"[^"]*"', 'Card_Icon = "%s"'%FIX[pid], ln)
            if 'Card_Icon' not in ln:
                new=re.sub(r'\s*Card_Mesh\s*=', ' Card_Icon = "%s" Card_Mesh ='%FIX[pid], ln, count=1) if 'Card_Mesh' in ln else ln.replace(' />', ' Card_Icon = "%s" />'%FIX[pid])
            fixed.append(pid); out.append(new); continue
        out.append(ln); continue
    out.append(ln)
newtext='\n'.join(out)
shutil.copy2(SRC, BAK)
open(SRC,'wb').write(b'\xff\xfe'+newtext.lstrip('\ufeff').encode('utf-16-le'))
data=open(SRC,'rb').read()
print('原条数', len(entry_re.findall(text)), '删', len(dropped), '改图标', len(fixed))
print('新文件', len(data), hashlib.sha256(data).hexdigest())
print('备份', BAK)
import xml.etree.ElementTree as ET
r=ET.parse(SRC).getroot(); print('解析OK, 剩余', len(r.findall('Pet')))
