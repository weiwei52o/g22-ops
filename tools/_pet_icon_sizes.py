import os, struct, xml.etree.ElementTree as ET, collections
ROOT=r'D:\MabinogiPotato'
pets=ET.parse(os.path.join(ROOT,r'data\db\pet\PetRaceDesc.xml')).getroot().findall('Pet')
def dds_info(path):
    with open(path,'rb') as f:
        head=f.read(128)
    if len(head)<128 or head[:4]!=b'DDS ': return None
    h=struct.unpack('<31I', head[4:128])
    height,width=h[2],h[3]
    fourcc=head[84:88]
    return width,height,fourcc.decode('ascii','ignore'),h
rows=[]
for q in pets:
    ci=q.get('Card_Icon')
    if not ci: 
        rows.append((q.get('ID'),None,'NOPATH',q.get('Card_Texture')))
        continue
    fp=os.path.join(ROOT, ci.replace('/', os.sep))
    if not os.path.exists(fp):
        rows.append((q.get('ID'),None,'MISSING',q.get('Card_Texture')))
        continue
    info=dds_info(fp)
    if not info:
        rows.append((q.get('ID'),None,'NOTDDS',q.get('Card_Texture')))
        continue
    w,hh,cc,_=info
    rows.append((q.get('ID'),(w,hh,cc),'%dx%d %s'%(w,hh,cc),q.get('Card_Texture')))
sizes=collections.Counter(r[2] for r in rows)
print('图标尺寸/格式分布:')
for k,v in sizes.most_common(15): print('  ',k,v)
print('\n非 64x64 DXT5 的:')
for r in rows:
    if isinstance(r[1],tuple) and r[1][:2]!=(64,64):
        print('  ',r[0],r[2],r[3])
