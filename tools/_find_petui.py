import sys, zlib, os
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
p=r'D:\MabinogiPotato\package\470_SQ.pack'
pk=pp.read_pack(p); data=open(p,'rb').read(); ds=pk['data_start']
kw='生成新的宠物角色'
hitfiles=[]
for e in pk['entries']:
    n=pp.entry_name(e)
    low=n.lower()
    if not (low.endswith('.txt') or low.endswith('.xml')): continue
    if not low.startswith('local'): continue
    try:
        raw=zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
    except Exception: continue
    for enc in ('utf-8','utf-16'):
        try: txt=raw.decode(enc); break
        except Exception: txt=None
    if txt and kw in txt:
        i=txt.find(kw)
        hitfiles.append((n, txt[max(0,i-300):i+200]))
print('命中文件', len(hitfiles))
for n,ctx in hitfiles[:5]:
    print('==',n); print(ctx.replace('\n','|')[-700:])
