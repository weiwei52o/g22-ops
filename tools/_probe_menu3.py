import re
p=r'D:\MabinogiPotato\data\db\urls.xml'
t=open(p,'rb').read().decode('utf-16')
print('chars', len(t), 'DungeonRanking 次数', t.count('DungeonRanking'))
for m in re.finditer(r'DungeonRanking\s*=\s*"([^"]*)"', t): print('  =', m.group(1))
for key in ['Homepage','HomePage','OfficialHome','Shop','CashShop','Cashshop','Website','Ranking','Board','ItemShop']:
    vals=re.findall(key+r'\s*=\s*"([^"]*)"', t)
    if vals: print(key, vals)
print('--- 菜单文案 ---')
for f,enc in [(r'D:\MabinogiPotato\data\local\xml\layout.china.txt','utf-8-sig'),(r'D:\MabinogiPotato\data\local\code\interface.china.txt','utf-8-sig')]:
    s=open(f,'rb').read().decode(enc, errors='ignore')
    for ln in s.split('\n'):
        if '官网主页' in ln or '游戏商店' in ln or '官方主页' in ln or '官网' in ln:
            print(f,'|',repr(ln.strip()))