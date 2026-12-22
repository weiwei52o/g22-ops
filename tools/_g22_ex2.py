import re,os,collections
def dec(p):
    b=open(p,'rb').read()
    if b[:2]==b'\xff\xfe': return b.decode('utf-16',errors='ignore')
    if b[:3]==b'\xef\xbb\xbf': return b[3:].decode('utf-8',errors='ignore')
    try: return b.decode('utf-8')
    except: return b.decode('utf-16',errors='ignore')

base=r'D:\g22\_newshop\server\GameServer64_ch1\data\db'
# 1. feature 开关机制：全库文本检索 gfCircleTreasureHunter（限定扩展名）
exts=('.xml','.txt','.cs','.ini','.json','.sql','.data','.mint')
skip=('_db','_attach','_tmp_db')
hits=[]
for root in [r'D:\g22\_newshop\server',r'D:\MabinogiPotato\data']:
    for dp,dn,fn in os.walk(root):
        dn[:]=[d for d in dn if d.lower() not in skip]
        for f in fn:
            if not f.lower().endswith(exts): continue
            p=os.path.join(dp,f)
            try:
                if os.path.getsize(p)>12*1024*1024: continue
                t=dec(p)
            except Exception: continue
            if 'gfCircleTreasureHunter' in t:
                hits.append((p,t.count('gfCircleTreasureHunter')))
print('=== gfCircleTreasureHunter 出现位置 ===')
for p,c in hits: print(c,p)