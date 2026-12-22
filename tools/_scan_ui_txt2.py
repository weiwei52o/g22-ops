import sys, zlib, os
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
targets = ['种族选择', '生成新的宠物角色', '请创建新的宠物']

def decs(raw):
    outs = []
    for enc in ('utf-16', 'utf-16-le', 'utf-8-sig', 'utf-8'):
        try: outs.append(raw.decode(enc))
        except Exception: pass
    return outs

def scan(name, raw):
    for t in decs(raw):
        for tg in targets:
            if tg in t:
                for ln in t.split('\n'):
                    if tg in ln:
                        print(name, '|', repr(ln.strip()[:90]))
                break

for e in pk['entries']:
    n = pp.entry_name(e)
    if n.lower().startswith('local\\xml') and n.lower().endswith('.txt'):
        try:
            scan(n, zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed'])))
        except Exception: pass

base = r'D:\MabinogiPotato\data\local\xml'
for f in os.listdir(base):
    if f.lower().endswith('.txt'):
        scan('data/' + f, open(os.path.join(base, f), 'rb').read())
