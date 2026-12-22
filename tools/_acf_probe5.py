import sys, zlib, os
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
from patch_pack import read_pack, entry_name, mt_crypt
pk = read_pack(r'D:\MabinogiPotato\package\470_SQ.pack')
data = pk['data']
outdir = r'D:\g22\_tools\_acf_dump'
for e in pk['entries']:
    n = entry_name(e)
    ln = n.lower()
    if ('newcharacter2' in ln) or ('renewal' in ln and ln.endswith('.xml')):
        blob = data[e['off']:e['off']+e['csize']]
        raw = zlib.decompress(mt_crypt(blob, e['seed']))
        enc = 'utf-16' if raw[:2] in (b'\xff\xfe', b'\xfe\xff') else 'utf-8'
        t = raw.decode(enc, 'ignore')
        print('%-80s %7d B  PreviewButton=%d 1440=%d CheckBox=%d' % (n, len(raw), t.count('PreviewButton'), t.count('1440'), t.count('CheckBox')))
        fn = os.path.join(outdir, n.replace('\\','_'))
        open(fn,'wb').write(raw)
