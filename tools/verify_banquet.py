# -*- coding: utf-8 -*-
import xml.etree.ElementTree as ET, hashlib, os
for tag, p in (('ch1', r'D:\g22\_newshop\server\GameServer64_ch1\data\db\Banquet.xml'),
               ('house', r'D:\g22\_newshop\server\GameServer64_house\data\db\Banquet.xml')):
    t = open(p, 'rb').read().decode('utf-16')
    body = t.split('?>', 1)[1]
    root = ET.fromstring(body)
    infos = root.findall('InfoList/Info')
    print('%s  root=%s  regionid=%s  Info 生效数=%d' % (tag, root.tag, root.get('regionid'), len(infos)))
    for i in infos:
        print('    ', dict(i.attrib))
    print('    SHA', hashlib.sha256(open(p,'rb').read()).hexdigest()[:16])
