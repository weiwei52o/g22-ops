import sys, zlib, re
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack=r'D:\MabinogiPotato\package\470_SQ.pack'
pk=pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
nm={pp.entry_name(e).lower():e for e in pk['entries']}
e=nm[r'db\urls.xml']
raw=zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
open(r'D:\g22\_tmp_wording\urls_pack.xml','wb').write(raw)
print('pack urls head', raw[:4], len(raw))
t=raw.decode('utf-8-sig')
for k in ['DungeonRanking','Ranking','HomePage','Shop','Website']:
    vals=re.findall(k+r'\s*=\s*"([^"]*)"', t)
    print(k, 'count', len(vals), vals[:3])
print('--- 第一段 Locale 全文 ---')
m=re.search(r'<Locale[^>]*>.*?</Locale>', t, re.S)
print(m.group(0)[:3500] if m else 'no locale')