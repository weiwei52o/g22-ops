import sys, zlib, re
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack=r'D:\MabinogiPotato\package\470_SQ.pack'
pk=pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
nm={pp.entry_name(e).lower():e for e in pk['entries']}
def get(n):
    e=nm[n]; return zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
lay=get(r'local\xml\layout.china.txt').decode('utf-8-sig')
lines=lay.split('\n')
for i,ln in enumerate(lines):
    if ln.startswith('2902\t'):
        a=max(0,i-12); b=min(len(lines),i+14)
        print('\n'.join('%d: %s'%(j+1,lines[j][:160]) for j in range(a,b)))
        break
print('=== 包内 urls 里 china 段全键 ===')
u=open(r'D:\g22\_tmp_wording\urls_pack.xml','rb').read().decode('utf-16')
for m in re.finditer(r'<Url Locale="china"[^>]*>', u):
    tag=m.group(0); print(len(tag),tag[:400]); break
print('=== 包内 urls 所有键名 ===')
keys=sorted(set(re.findall(r'(\w+)="', u)))
print(keys)