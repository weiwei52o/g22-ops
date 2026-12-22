import re, os, xml.etree.ElementTree as ET
p=r'D:\g22\_tools\_pet561.xml'
raw=open(p,'rb').read().decode('utf-16')
print('CRLF', raw.count('\r\n'), '头', raw[:20])
root=ET.fromstring(raw.encode('utf-16'))
kids=list(root)
print('解析OK 子节点', len(kids))
bad=0; has_child=0
for q in kids:
    if len(list(q)): has_child+=1
print('含子节点的 Pet', has_child)
# ID 唯一 / 图标存在
ids=[q.get('ID') for q in kids]
print('唯一', len(set(ids)), '总数', len(ids))
miss=[(q.get('ID'),q.get('Card_Icon')) for q in kids if not os.path.exists(os.path.join(r'D:\MabinogiPotato', (q.get('Card_Icon') or 'x').replace('/',os.sep)))]
print('图标缺失', len(miss), miss[:5])
print('仍含33000-33101', len([i for i in ids if i and i.startswith('33')]))
