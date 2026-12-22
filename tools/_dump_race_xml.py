import sys, zlib
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
def get(entry):
    for e in pk['entries']:
        if pp.entry_name(e).lower()==entry.lower():
            return zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
raw = get(r'db\race.xml')
print('大小', len(raw), '前 2 字节', raw[:2])
t = raw.decode('utf-16' if raw[:2]==b'\xff\xfe' else 'utf-8', errors='ignore')
print(t[:600])
for pid in ['200101','490344','9780']:
    i = t.find('"%s"' % pid)
    print(pid, '位置', i, t[max(0,i-200):i+200].replace('\r','') if i>=0 else '')
print('包含 200101 次数', t.count('200101'))
