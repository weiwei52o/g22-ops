import re,sys
raw=open(r'D:\MabinogiPotato\package\470_SQ.pack','rb').read()
# 列出包内 db\pet 下条目及大小（用之前脚本的解析口径：读取 index）
idx=raw[raw.rfind(b'PKGV2') if b'PKGV2' in raw else 0:]
print('pack size', len(raw))
for name in [b'db\\pet\\petracedesc.xml', b'db\\pet\\petagetable.xml', b'db\\pet\\petskilltable.xml', b'db\\pet\\petgenerationtable.xml']:
    n=raw.count(name)
    print(name.decode(), '出现', n, '次')
