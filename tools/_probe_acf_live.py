import sys, zlib, re
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp

PACK = r'D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack'
pk = pp.read_pack(PACK)
names = [pp.entry_name(e) for e in pk['entries']]
hits = [n for n in names if 'appearancechangeframe' in n.lower() or 'selectcolor' in n.lower()]
print('匹配条目:')
for n in hits:
    print('  ', n, len([x for x in names if x.lower()==n.lower()]))

for n in hits:
    try:
        content = pk_extract = None
        e = [x for x in pk['entries'] if pp.entry_name(x).lower()==n.lower()][0]
        data = pp.extract(pk, e)
        c = data.decode('utf-16', errors='replace')
        for k in ('AppearanceChangeFrame','SelectColorFrame','SelectColorBox'):
            for m in re.finditer(r'<[^>]*name="%s"[^>]*>' % k, c):
                tag = m.group(0)
                h = re.search(r'height="([^"]*)"', tag)
                w = re.search(r'width="([^"]*)"', tag)
                print('   ', n, k, 'w=%s h=%s' % (w.group(1) if w else '-', h.group(1) if h else '-'))
    except Exception as ex:
        print('   解压失败', n, ex)
