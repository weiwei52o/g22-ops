# -*- coding: utf-8 -*-
import zipfile, hashlib
z=zipfile.ZipFile(r"D:\g22\server_yd\server\GameServer64_ch1\data.zip")
targets=[n for n in z.namelist() if "skillleveldescription" in n.lower() and n.lower().endswith(".txt")]
print("data.zip 内 skillleveldescription txt:", targets)
for n in targets:
    b=z.read(n)
    print(f"  {len(b)} B  sha={hashlib.sha256(b).hexdigest()[:16]}  {n}")
print("data 目录版: 3602560 B sha=b26cfec41200fca3")
z.close()
