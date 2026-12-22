import os, xml.etree.ElementTree as ET
ROOT=r'D:\MabinogiPotato'
IMG=os.path.join(ROOT,r'data\gfx\image')
files={f.lower(): f for f in os.listdir(IMG) if f.lower().endswith('.dds')}
pets=ET.parse(os.path.join(ROOT,r'data\db\pet\PetRaceDesc.xml')).getroot().findall('Pet')
GEN={'penguin':'gui_miniportrait_card_pet_penguin.dds','cat':'gui_miniportrait_card_pet_cat.dds',
     'sheep':'gui_miniportrait_card_pet_sheep.dds','horse':'gui_miniportrait_card_pet_whitehorse.dds',
     'bear':'gui_miniportrait_card_pet_bear.dds','fox':'gui_miniportrait_card_pet_fox.dds'}
def species(q):
    d=(q.get('Init_Desc') or '')+(q.get('Card_Texture') or '')
    for k in ('펭귄','penguin','企鹅','펭'): 
        if k in d: return 'penguin'
    for k in ('양','sheep'):
        if k in d: return 'sheep'
    for k in ('고양이','cat','냥'):
        if k in d: return 'cat'
    for k in ('근두운','cloud','말','horse'):
        if k in d: return 'horse'
    for k in ('판다','panda','곰','bear','베어'):
        if k in d: return 'bear'
    return None
miss=[]
for q in pets:
    ci=q.get('Card_Icon')
    if not ci: miss.append((q,'NONE',None)); continue
    fp=os.path.join(ROOT, ci.replace('/',os.sep))
    base=os.path.basename(ci).lower()
    if os.path.exists(fp): continue
    if base in files:
        fix='data/gfx/image/'+files[base]; miss.append((q,'CASE',fix)); continue
    sp=species(q)
    if sp: miss.append((q,'GEN', 'data/gfx/image/'+GEN[sp])); continue
    miss.append((q,'NOFIX',None))
print('缺图标', len(miss))
for q,kind,fix in miss:
    print(' ', q.get('ID'), kind, (q.get('Card_Icon') or ''), '->', fix, '|', (q.get('Init_Desc') or '')[:26])
