import sys, zlib, re, os
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp

pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack)
data = open(pack,'rb').read()
ds = pk['data_start']
nm = {pp.entry_name(e).lower().replace('/', '\\'): e for e in pk['entries']}

for cand in [r'db\itemdb.xml', r'data\db\itemdb.xml', r'db\itemdb_local.xml']:
    if cand in nm:
        e = nm[cand]
        raw = zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
        print("命中:", cand, "解压大小:", len(raw), "头:", raw[:4])
        out = r'D:\g22\_tmp_clientdb'
        os.makedirs(out, exist_ok=True)
        open(os.path.join(out, 'itemdb_client.xml'), 'wb').write(raw)
        # 统计
        if raw[:2]==b'\xff\xfe': t = raw[2:].decode('utf-16-le','replace')
        elif raw[:3]==b'\xef\xbb\xbf': t = raw[3:].decode('utf-8','replace')
        else: t = raw.decode('utf-8','replace')
        ids = set(int(x) for x in re.findall(r'<Mabi_Item ID="(\d+)"', t))
        print("客户端物品数:", len(ids))
        break
else:
    print("未找到 itemdb 条目，列出 db 下前 40 个条目：")
    n=0
    for k in nm:
        if k.startswith('db\\'):
            print("  ", k); n+=1
            if n>40: break
