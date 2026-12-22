import re
t = open(r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml', 'rb').read().decode('utf-8-sig')
d = {}
for m in re.finditer(r'<Mabi_Item\s+([^>]*?)/>', t):
    a = dict(re.findall(r'([\w]+)="([^"]*)"', m.group(1)))
    d[a.get('ID')] = a
for i in ('2000', '2001', '50100951', '60010030', '50100949', '50100948'):
    a = d.get(i)
    if not a:
        print(i, '无')
        continue
    print(i, {k: a.get(k) for k in ('Category', 'Attr_ActionFlag', 'Inv_XSize', 'Inv_YSize', 'Bundle_Max', 'File_InvImage')})