# -*- coding: utf-8 -*-
import sys, os, re, zlib
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
from patch_pack import read_pack, entry_name, mt_crypt
pk = read_pack(r"D:\MabinogiPotato\package\470_SQ.pack")
data = pk["data"]; fmt = pk["fmt"]
outdir = r"D:\g22\_tools\_pkx"
os.makedirs(outdir, exist_ok=True)

def get(name):
    for e in pk["entries"]:
        if entry_name(e).lower()==name.lower():
            raw = data[e["off"]:e["off"]+e["csize"]]
            if fmt != 1: raw = mt_crypt(raw, e["seed"])
            return zlib.decompress(raw), e
    return None, None

for n in ["db\\attendance.xml","db\\BasicEventList.xml"]:
    buf,e = get(n)
    if buf is None:
        print(n,"缺失"); continue
    print("==",n,"usize",e["usize"])
    head = buf[:2]
    enc = "utf-16" if head in (b"\xff\xfe",b"\xfe\xff") else "utf-8"
    s = buf.decode(enc, "replace")
    fn = os.path.join(outdir, os.path.basename(n))
    io=open(fn,"w",encoding="utf-8"); io.write(s); io.close()
    if "attendance" in n.lower():
        vals=[int(x) for x in re.findall(r'TotalDay="(\d+)"', s)]
        nz=[v for v in vals if v>0]
        print("  TotalDay 条目",len(vals),"非0",len(nz),"值",nz[:10])
    else:
        print("  Attendance出现", len(re.findall("Attendance", s, re.I)), "签到", s.count("签到"), "保存", fn)
