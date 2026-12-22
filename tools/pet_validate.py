import os, xml.etree.ElementTree as ET
D = r'D:\g22\_extract_g22srv_full\server\LoginServer64\data\db\Pet'
for f in ('PetRaceDesc.xml','PetAgeTable.xml','PetColorSet.xml','PetSkillTable.xml','PetGenerationTable.xml','PetRebirthTable.xml'):
    p = os.path.join(D, f)
    raw = open(p,'rb').read()
    t = raw[2:].decode('utf-16-le') if raw[:2]==b'\xff\xfe' else raw.decode('utf-8')
    try:
        root = ET.fromstring(t.lstrip('\ufeff'))
        print(f, 'OK 根', root.tag, '子节点', len(list(root)), '大小', len(raw))
    except Exception as e:
        print(f, '解析失败', e, '大小', len(raw))
