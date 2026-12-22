import os
p = r'D:\MabinogiPotato\data\local\xml\ItemDB.china.txt'
b = open(p, 'rb').read()
t = b.decode('utf-16') if b[:2] == b'\xff\xfe' else b.decode('utf-8-sig', errors='ignore')
hits = [(ln.split('\t')[0].strip(), ln.split('\t', 1)[1].strip()) for ln in t.split('\n') if '\t' in ln and '宠物卡' in ln.split('\t', 1)[1]]
print('含宠物卡的行', len(hits))
for k, v in hits[:15]: print(k, repr(v[:60]))
