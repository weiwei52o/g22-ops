import sys, struct, zlib, hashlib
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
from patch_pack import read_pack, entry_name, mt_crypt
pk = read_pack(r'D:\MabinogiPotato\package\470_SQ.pack')
want = {
 'db\\layout2\\newcharacter\\renewal\\newcharacter2renewal.xml': r'D:\g22\_tools\_fix_preview_1206\newcharacter2renewal.xml',
 'db\\layout2\\equipmentcollection\\firstlayer\\secondlayer\\appearancechangeframe.xml': r'D:\g22\_tools\_fix_preview_1206\appearancechangeframe.xml',
}
for e in pk['entries']:
    n = entry_name(e)
    if n in want:
        raw = mt_crypt(pk['data'][e['off']:e['off']+e['csize']], e['seed'])
        dec = zlib.decompress(raw)
        loc = open(want[n],'rb').read()
        print('%-95s size=%-6d sha_match=%s' % (n, len(dec), hashlib.sha256(dec).hexdigest()==hashlib.sha256(loc).hexdigest()))
        t = dec.decode('utf-16')
        for line in t.split('\r\n'):
            if 'Preview' in line: print('     ', line.strip()[:170])
