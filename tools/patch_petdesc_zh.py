# -*- coding: utf-8 -*-
"""把 PetRaceDesc.xml 里韩文 Init_Desc 换成中文，并修卡面纹理错指向。"""
import re, sys, os
sys.path.insert(0, r"D:\g22\_tools")
from petdesc_zh import DESC, BY_ID, TEX_FIX

src, dst = sys.argv[1], sys.argv[2]
raw = open(src, "rb").read()
txt = raw.decode("utf-16")

def repl(m):
    s = m.group(0)
    pid = re.search(r'\bID\s*=\s*"(\d+)"', s).group(1)
    dm = re.search(r'\bInit_Desc\s*=\s*"([^"]*)"', s)
    old = dm.group(1) if dm else ""
    new = DESC.get(old) or DESC.get(old.strip())
    if not new:
        new = BY_ID.get(pid, "")
    if new and new != old:
        if dm:
            s = s[:dm.start(1)] + new + s[dm.end(1):]
        else:
            s = s.replace('<Pet ', '<Pet Init_Desc = "%s" ' % new, 1)
    for bad, good in TEX_FIX.items():
        s = s.replace('"%s"' % bad, '"%s"' % good)
    return s

out = re.sub(r"<Pet\s+[^>]*/>", repl, txt)
hangul = len(re.findall(r"[가-힣]", out))
open(dst, "wb").write(out.encode("utf-16"))
# 编码要带 BOM
print("src=%d dst=%d hangul_left=%d" % (os.path.getsize(src), os.path.getsize(dst), hangul))
