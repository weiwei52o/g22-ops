import sys, zlib
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pk = pp.read_pack(r'D:\MabinogiPotato\package\470_SQ.pack'); data=open(r'D:\MabinogiPotato\package\470_SQ.pack','rb').read(); ds=pk['data_start']
nm = {}
for e in pk['entries']: nm.setdefault(pp.entry_name(e).lower(), e)
def get(entry):
    e = nm.get(entry.lower())
    return zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed'])) if e else None
def keys(raw, enc):
    t = raw.decode(enc, errors='ignore')
    return [int(x.split('\t')[0]) for x in t.split('\n') if '\t' in x and x.split('\t')[0].strip().isdigit()]
kp = keys(get(r'local\xml\race.china.txt'), 'utf-8-sig')
kd = keys(open(r'D:\MabinogiPotato\data\local\xml\Race.china.txt','rb').read(), 'utf-16')
print('包内 key 数', len(kp), 'max', max(kp), '>=110000', sum(1 for k in kp if k>=110000))
print('data key 数', len(kd), 'max', max(kd), '>=110000', sum(1 for k in kd if k>=110000))
print('包内是否升序', kp == sorted(kp), '| data 升序', kd == sorted(kd))
