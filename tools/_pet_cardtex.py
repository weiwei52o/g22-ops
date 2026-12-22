import os, struct, xml.etree.ElementTree as ET, collections
ROOT=r'D:\MabinogiPotato'
CARD=os.path.join(ROOT,r'data\material\etc\pet_card')
pets=ET.parse(os.path.join(ROOT,r'data\db\pet\PetRaceDesc.xml')).getroot().findall('Pet')
def dds(fp):
    with open(fp,'rb') as f: head=f.read(128)
    if head[:4]!=b'DDS ': return None
    h=struct.unpack('<31I', head[4:128])
    return h[2],h[3],head[84:88].decode('ascii','ignore'),h[7],os.path.getsize(fp)
cnt=collections.Counter()
bad=[]
for q in pets:
    ct=q.get('Card_Texture')
    if not ct: cnt['无纹理名']+=1; bad.append((q.get('ID'),'NO_NAME')); continue
    fp=os.path.join(CARD, ct+'.dds')
    if not os.path.exists(fp):
        cnt['文件不存在']+=1; bad.append((q.get('ID'),ct,'MISSING')); continue
    info=dds(fp)
    if not info: cnt['非DDS']+=1; bad.append((q.get('ID'),ct,'NOTDDS')); continue
    tag='%dx%d %s mip%d %dB'%(info[0],info[1],info[2],info[3],info[4])
    cnt[tag]+=1
    if info[4] < 16000: bad.append((q.get('ID'),ct,'SIZE_'+tag))
print('卡面纹理分布:')
for k,v in cnt.most_common(20): print('  ',k,v)
print('\n异常卡面:', len(bad))
for b in bad[:60]: print('  ',b)
