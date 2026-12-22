# -*- coding: utf-8 -*-
import re, collections
p = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\Race.xml"
raw = open(p, 'rb').read()
print("前 8 字节:", raw[:8])
if raw[:2] == b'\xff\xfe':
    txt = raw.decode('utf-16-le'); enc='utf-16-le'
elif raw[:2] == b'\xfe\xff':
    txt = raw.decode('utf-16-be'); enc='utf-16-be'
elif raw[:3] == b'\xef\xbb\xbf':
    txt = raw[3:].decode('utf-8'); enc='utf-8-sig'
else:
    txt = raw.decode('utf-8', errors='replace'); enc='utf-8'
print("编码:", enc, "字符数:", len(txt))

ids = [int(m.group(1)) for m in re.finditer(r'<Race\b[^>]*?\bID\s*=\s*"(\d+)"', txt)]
print("Race 条目数:", len(ids))
print("73 开头:", sorted([i for i in ids if str(i).startswith('73')])[:80])
print("\n=== 7302xx 逐个查 ===")
for rid in list(range(730201, 730212)):
    m = re.search(r'<Race\b[^>]*?\bID\s*=\s*"%d"' % rid, txt)
    if m:
        s = m.start(); print(f"  {rid}: 存在 -> {txt[s:s+300].replace(chr(9),' ')[:300]}")
    else:
        print(f"  {rid}: 无")
print("\n=== PetPartner 相关 ===")
for kw in ['PetPartner','Partner','Maid','Butler']:
    idxs = [m.start() for m in re.finditer(kw, txt)]
    print(f"  '{kw}' 出现 {len(idxs)} 次")