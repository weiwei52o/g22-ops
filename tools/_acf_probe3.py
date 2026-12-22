import sys, zlib, io, os
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
from patch_pack import read_pack, entry_name, mt_crypt
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = read_pack(pack)
data = pk['data']
outdir = r'D:\g22\_tools\_acf_dump'
os.makedirs(outdir, exist_ok=True)
for e in pk['entries']:
    n = entry_name(e)
    if 'appearance' in n.lower():
        blob = data[e['off']:e['off']+e['csize']]
        raw = zlib.decompress(mt_crypt(blob, e['seed']))
        fn = os.path.join(outdir, n.replace('\\','_') + '.xml')
        open(fn,'wb').write(raw)
        txt = raw.decode('utf-8','ignore')
        print('%-95s %6d B  PreviewButton=%d' % (n, len(raw), txt.count('PreviewButton')))
