import re, io
p=r'D:\MabinogiPotato\data\db\urls.xml'
raw=open(p,'rb').read()
print('bytes', len(raw), raw[:4])
t=raw.decode('utf-8-sig')
print('DungeonRanking 命中:', len(re.findall('DungeonRanking', t)))
for m in re.finditer(r'DungeonRanking\s*=\s*"([^"]*)"', t):
    print('  DungeonRanking =', m.group(1))
# 打印前 3 个 Locale 段的键值样例
for key in ['Homepage','HomePage','Official','Shop','CashShop','cashshop','Website','Ranking','Board']:
    vals=re.findall(key+r'\s*=\s*"([^"]*)"', t)
    if vals: print(key, vals[:6])
print('--- 官网主页 / 游戏商店 搜索 ---')
for f in [p, r'D:\MabinogiPotato\data\local\xml\layout.china.txt']:
    b=open(f,'rb').read()
    for enc in ('utf-8-sig',):
        s=b.decode(enc, errors='ignore')
        for ln in s.split('\n'):
            if '官网主页' in ln or '游戏商店' in ln or '官方主页' in ln:
                print(f, '|', repr(ln.strip()))