import re
itemdb = open(r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml', 'rb').read().decode('utf-8-sig')
have = set(re.findall(r'<Mabi_Item\s+ID="(\d+)"', itemdb))
txt = open(r'D:\g22\_newshop\server\GameServer64_ch1\data\db\RandomItemSet.xml', 'rb').read().decode('utf-16')
body = re.search(r'(?s)<Set id="3001">(.*?)</Set>', txt).group(1)
lines = body.split('\n')
print('组 3001 行数', len(lines))
for i, l in enumerate(lines, 1):
    m = re.search(r'id:(\d+)', l)
    if m and m.group(1) not in have:
        print('缺物品 ->', m.group(1), '|', l.strip())