# -*- coding: utf-8 -*-
import re
base = r"D:\g22\_backup\lemon_partner_fix_20261205"
racexml = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\Race.xml"

rawr = open(racexml, "rb").read()
raws = rawr.decode("utf-16-le", "ignore") if rawr[:2]==b"\xff\xfe" else rawr.decode("utf-8","ignore")
races = set(re.findall(r'<Race\s+ID="(\d+)"', raws))

rows=[]
for line in open(base+r"\switch_uniq.tsv", encoding="utf-8"):
    line=line.rstrip("\n")
    if not line: continue
    sc,name,cls,rid = line.split("\t")
    rows.append((sc,name,int(cls),int(rid)))

bad = [r for r in rows if str(r[3]) not in races]
good = [r for r in rows if str(r[3]) in races]
print(f"唯一匹配 {len(rows)} | 种族有效 {len(good)} | 种族无效 {len(bad)}")
for b in bad: print("  无效:", b)

with open(base+r"\switch_158.sql","w",encoding="utf-8",newline="\n") as f:
    f.write("BEGIN TRANSACTION;\n")
    for sc,name,cls,rid in good:
        f.write(f"UPDATE webshop.dbo.product SET classid={rid} WHERE salecode={sc} AND classid={cls};\n")
    f.write("COMMIT;\n")
print("已生成 switch_158.sql")
