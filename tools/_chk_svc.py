import re
p = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml"
raw = open(p,'rb').read()
if raw[:3] == b'\xef\xbb\xbf':
    text = raw[3:].decode('utf-8')
elif raw[:2] == b'\xff\xfe':
    text = raw[2:].decode('utf-16-le')
else:
    text = raw.decode('utf-8', errors='replace')
ids = set(int(x) for x in re.findall(r'<Mabi_Item ID="(\d+)"', text))

rows = [l for l in open(r"D:\g22\_tools\_onsale_svc.tsv", encoding='utf-8').read().splitlines() if l.strip()]
missing = []
for line in rows:
    f = line.split('\t')
    code, name, typ, cid = f[0], f[1], int(f[2]), int(f[3])
    if cid not in ids:
        missing.append((code, name, typ, cid))
print("在售 type5/6/7:", len(rows), " 缺失:", len(missing))
for m in missing:
    print(f"  code={m[0]} type={m[2]} cid={m[3]} name={m[1]}")
