import sys, zlib, re
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pk = pp.read_pack(r'D:\MabinogiPotato\package\470_SQ.pack'); data=open(r'D:\MabinogiPotato\package\470_SQ.pack','rb').read(); ds=pk['data_start']
nm = {}
for e in pk['entries']: nm.setdefault(pp.entry_name(e).lower(), e)
def get(entry):
    e = nm.get(entry.lower())
    return zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed'])) if e else None
t = get(r'local\xml\layout.china.txt').decode('utf-8-sig', errors='ignore')
for ln in t.split('\n'):
    if '生成新的宠物角色' in ln or '种族选择' in ln:
        print(repr(ln.strip()))
