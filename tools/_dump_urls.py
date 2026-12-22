# -*- coding: utf-8 -*-
import sys, struct, zlib, os, re
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
HEADER_LEN = 544
pack = r"D:\MabinogiPotato\package\470_SQ.pack"
want = {r"db\urls.xml", r"db\banquet.xml"}

f = open(pack, "rb")
hdr = f.read(HEADER_LEN)
count, list_len, blank, data_len = struct.unpack_from("<iiIi", hdr, 512)
lb = f.read(list_len)
p = 0
res = {}
for _ in range(count):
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
    if nm in want:
        f.seek(HEADER_LEN + list_len + off)
        raw = f.read(csize)
        try:
            d = zlib.decompress(pp.mt_crypt(raw, seed)) if flag else raw
        except Exception:
            d = zlib.decompress(raw)
        res[nm] = d
f.close()

t = res.get(r"db\urls.xml", b"").decode("utf-16", "replace")
print("=== 客户端 urls.xml 关键项 ===")
keys = ["HomePage", "ShopMainPage", "ShopCashShopPage", "CreateAccountPage", "GuildListPage",
        "ErinnOnQueryPage", "MobileAuthEventPage", "ShopServicesPage", "SupportPage", "CustomerCenter"]
for k in keys:
    m = re.search(k + r'="([^"]*)"', t)
    if m:
        v = m.group(1)
        flag = "rd" if "rd.343499" in v else ("官方/外部" if v.startswith("http") else "相对")
        print(f"  {k:24} [{flag}] {v[:110]}")
n_ext = len([1 for m in re.finditer(r'="(https?://[^"]*)"', t) if "rd.343499" not in m.group(1)])
n_all = len(re.findall(r'="https?://', t))
print(f"  全部 URL: {n_all} 条，其中非 rd 域名: {n_ext} 条")

b = res.get(r"db\banquet.xml", b"").decode("utf-16", "replace")
print("\n=== 客户端 banquet.xml ===")
print("  长度", len(b), " 行数", len(b.splitlines()))
print("  ", b[:200].replace("\r", "").replace("\n", " | "))
