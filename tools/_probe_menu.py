import sys, zlib
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack=r'D:\MabinogiPotato\package\470_SQ.pack'
pk=pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
nm={}
for e in pk['entries']: nm.setdefault(pp.entry_name(e).lower(), e)
def get(n):
    e=nm[n.lower()]; return zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
urls=get(r'data\db\urls.xml').decode('utf-8-sig')
print('urls len', len(urls))
import re
for key in ['DungeonRanking','Homepage','Home','Official','Shop','CashShop','Website','Wiki']:
    for m in re.finditer(key+r'\s*=\s*"([^"]*)"', urls):
        print(key,'=',m.group(1))
# 找官网主页
for n,enc in [(r'local\xml\layout.china.txt','utf-8-sig'),(r'local\code\interface.china.txt','utf-8-sig')]:
    t=get(n).decode(enc)
    for ln in t.split('\n'):
        if '官网主页' in ln or '游戏商店' in ln:
            print(n,'|',repr(ln.strip()))