import re, collections
t = open(r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml', 'rb').read().decode('utf-8-sig')
print('条目数', t.count('<Mabi_Item '))
c = collections.Counter(re.findall(r'Category="([^"]*destroytime_20min[^"]*)"', t))
print('destroytime_20min 条目数', sum(c.values()))
c2 = collections.Counter(re.findall(r'Category="([^"]*)"', t))
print('Category 种类', len(c2))
for k, v in c2.most_common(8):
    print('  ', v, k)