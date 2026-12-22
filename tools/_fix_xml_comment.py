import re, io, io as _io, xml.etree.ElementTree as ET

paths = [r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml',
         r'D:\g22\_newshop\server\GameServer64_house\data\db\itemdb.xml',
         r'D:\g22\_newshop\server\NpcClient_ch1\data\db\itemdb.xml',
         r'D:\g22\_newshop\server\NpcClient_ch2\data\db\itemdb.xml',
         r'D:\g22\_newshop\server\NpcClient_ch3\data\db\itemdb.xml',
         r'D:\g22\_newshop\server\Coordinator64\data\db\itemdb.xml',
         r'D:\g22\_newshop\server\AuctionServer\data\db\itemdb.xml']
pat = re.compile(r'<!-{2,}([^<>]*?)-{2,}>')

for p in paths:
    raw = open(p, 'rb').read()
    txt = raw.decode('utf-8-sig')
    bad = pat.findall(txt)
    if not bad:
        print(p.split('\\')[-3], '无非法注释'); continue
    def repl(m):
        inner = m.group(1).strip().strip('-').strip()
        return '<!-- %s -->' % inner
    new = pat.sub(repl, txt)
    open(p + '.bak_20261215_commentfix', 'wb').write(raw)
    with _io.open(p, 'w', encoding='utf-8-sig', newline='') as f:
        f.write(new)
    print(p.split('\\')[-3], '修复非法注释', len(bad), '处 ->', bad[:3])
    try:
        ET.fromstring(new)
        print('   XML 现在可严格解析 OK')
    except Exception as e:
        print('   仍有问题:', e)