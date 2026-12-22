# -*- coding: utf-8 -*-
import zipfile
z=zipfile.ZipFile(r"D:\g22\server_yd\server\GameServer64_ch1\data.zip")
names=z.namelist()
print("条目总数", len(names))
hits=[n for n in names if ("skill" in n.lower()) and n.lower().endswith(".xml")]
print("skill xml 条目", len(hits))
for n in hits[:40]:
    i=z.getinfo(n)
    print(f"{i.file_size:>9} {n}")
