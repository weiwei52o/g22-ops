# -*- coding: utf-8 -*-
import sys, struct, zlib, os, re
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp

HEADER_LEN = 544
pack = r"D:\MabinogiPotato\package\470_SQ.pack"
OUT = r"D:\g22\_tools\_out"
os.makedirs(OUT, exist_ok=True)

f = open(pack, "rb")
hdr = f.read(HEADER_LEN)
count, list_len, blank, data_len = struct.unpack_from("<iiIi", hdr, 512)
lb = f.read(list_len)

p = 0
ents = []
for i in range(count):
    nt = lb[p]; p += 1
    if nt <= 3:
        size = 0x10 * (nt + 1); name = lb[p:p+size-1]; p += size - 1
    elif nt == 4:
        name = lb[p:p+0x5F]; p += 0x5F
    elif nt == 5:
        size = struct.unpack_from("<I", lb, p)[0]; p += 4; name = lb[p:p+size]; p += size
    else:
        break
    seed, zero, off, csize, usize, flag = struct.unpack_from("<IIIIII", lb, p)
    p += 64
    nm = name.split(b"\0")[0].decode("utf-8", "replace")
    ents.append((nm, seed, off, csize, usize, flag))

def get(seed, off, csize, usize, flag):
    f.seek(HEADER_LEN + list_len + off)
    raw = f.read(csize)
    if flag == 0:
        return raw
    try:
        return zlib.decompress(pp.mt_crypt(raw, seed))
    except Exception:
        return zlib.decompress(raw)

targets = ["attendance", "newattendance"]
for nm, seed, off, csize, usize, flag in ents:
    low = nm.lower()
    if any(t in low for t in targets):
        try:
            d = get(seed, off, csize, usize, flag)
            fn = os.path.join(OUT, nm.replace("\\", "_"))
            open(fn, "wb").write(d)
            print(f"{nm}  off={off} csize={csize} usize={usize} flag={flag}  -> {fn}")
            head = d[:2]
            enc = "utf-16" if head == b"\xff\xfe" else "utf-8"
            try:
                t = d.decode(enc, "replace")
                for key in ("TotalDay=", "MaxDay=", "AttendanceSet", "AttendanceInfo "):
                    for m in re.finditer(key + r'[^ >]{0,20}', t):
                        print("     ", m.group(0))
            except Exception as e:
                print("     decode err", e)
        except Exception as e:
            print(nm, "ERR", e)
f.close()
