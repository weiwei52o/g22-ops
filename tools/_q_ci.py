import os, re, xml.etree.ElementTree as ET
x=r"D:\g22\_tools\_extract\petracedesc.xml"
dds_dir=r"D:\MabinogiPotato\data\gfx\image"
raw=open(x,'rb').read()
try:
    txt=raw.decode('utf-16')
except: txt=raw.decode('utf-8','ignore')
root=ET.fromstring(txt)
rows={}
for race in root.iter():
    pass
# 遍历 Race 节点
for r in root:
    cls=r.findtext('PetClassID') or r.get('ID') or ''
    ci=''
    for tag in ['Card_Icon','PetCardIcon','MiniPortrait']:
        v=r.findtext(tag)
        if v: ci=v; break
    name=r.findtext('Name') or ''
    if ci: rows[ci.strip()]=name
print("带Card_Icon的条数", len(rows))