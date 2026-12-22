# -*- coding: utf-8 -*-
import sys, os, re, zlib
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
pack = r"D:\MabinogiPotato\package\470_SQ.pack"
SRV = r"D:\g22\_newshop\server\GameServer64_ch1\data\db"
OUT = r"D:\g22\_tools\_out"

cases = {r"db\pet\petskilltable.xml": ("petskilltable", 62710),
         r"db\collectingform.xml": ("collectingform", 12389)}

for t, (short, cap) in cases.items():
    raw = open(os.path.join(SRV, t.replace("\\", os.sep)[3:]), "rb").read()
    s = raw.decode("utf-16")
    s = re.sub(r'<!--.*?-->', '', s, flags=re.S)
    s = re.sub(r'>\s+<', '><', s)
    s = re.sub(r'\s{2,}', ' ', s)      # 属性/文本间多空格折叠
    s = s.replace("\r", "").replace("\n", "")
    s = s.strip()
    out = s.encode("utf-16")
    blob = pp.mt_crypt(zlib.compress(out, 9), 12345)
    ok = len(blob) <= cap
    print("%-30s cap=%6d  内容=%8d  压缩=%7d  %s" % (t, cap, len(out), len(blob), "可塞" if ok else "差 %d" % (len(blob)-cap)))
    if ok:
        open(os.path.join(OUT, "slim2_" + short + ".xml"), "wb").write(out)
        print("     -> slim2_%s.xml" % short)
