# -*- coding: utf-8 -*-
import os, hashlib
BASE1 = r'D:\g22\_newshop\server\GameServer64_ch1\data'
BASE2 = r'D:\g22\_newshop\server\GameServer64_house\data'
print('=== 1) house 服 Banquet.xml 是否存在 / 是否一致 ===')
p2 = os.path.join(BASE2, 'db', 'Banquet.xml')
print('存在:', os.path.exists(p2))
if os.path.exists(p2):
    h1 = hashlib.sha256(open(os.path.join(BASE1,'db','Banquet.xml'),'rb').read()).hexdigest()[:16]
    h2 = hashlib.sha256(open(p2,'rb').read()).hexdigest()[:16]
    print('ch1 SHA:', h1, ' house SHA:', h2, ' 一致:', h1==h2)

print()
print('=== 2) 全 data 搜 gfG16BanquetRenewal ===')
for base in (BASE1, BASE2):
    for dirpath, dirs, files in os.walk(base):
        for fn in files:
            if not fn.lower().endswith(('.xml','.txt','.ini','.data','.mint')): continue
            p=os.path.join(dirpath,fn)
            try: raw=open(p,'rb').read()
            except Exception: continue
            hit = b'gfG16BanquetRenewal' in raw
            if not hit:
                # UTF-16 下字符串被拆成带 \x00，直接搜字节不可靠 -> 解码
                txt=None
                for enc in ('utf-16','utf-8'):
                    try:
                        c=raw.decode(enc)
                        if enc=='utf-8' and '\x00' in c[:40]: continue
                        txt=c; break
                    except Exception: continue
                if txt and 'gfG16BanquetRenewal' in txt: hit=True
            if hit:
                print('  [%s] %s' % ('ch1' if base==BASE1 else 'house', p.replace(base,'..')))

print()
print('=== 3) 全 data 搜 Banquet 关键词（文件名+内容粗筛）===')
for base in (BASE1,):
    for dirpath, dirs, files in os.walk(base):
        for fn in files:
            if 'anquet' in fn or fn.lower().startswith('banquet'):
                print('  文件名:', os.path.join(dirpath,fn).replace(base,'..'))
