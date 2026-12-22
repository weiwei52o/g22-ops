import re
p=r'D:\MabinogiPotato\Client.exe'
b=open(p,'rb').read()
print('size',len(b))
for pat in [b'DungeonRanking', b'Gacha', b'GachaLog', b'gacha', b'Ranking', b'dungeonboard', b'HomePage']:
    idxs=[m.start() for m in re.finditer(pat,b)]
    print(pat, len(idxs))
    for i in idxs[:6]:
        print('   ...', b[max(0,i-60):i+60].decode('latin-1').replace('\x00',''))