# -*- coding: utf-8 -*-
"""读卖家 6 个商业 NPC 脚本，提取功能要点。"""
import os, re

ROOT = r"D:\g22\_newshop\server\GameServer64_ch1\data\script\Zhengzong"
TARGETS = [
    "itemnpc\\vippanel.mint",
    "itemnpc\\gmpanel.mint",
    "itemnpc\\moneypanel.mint",
    "itemnpc\\saodang.mint",
    "blackmarket.mint",
    "xinshou.mint",
]

def read_any(p):
    b = open(p, "rb").read()
    for enc in ("utf-16-le", "utf-8", "gb18030"):
        try:
            t = b.decode(enc)
            if t.count("\ufffd") < 5:
                return t, enc
        except Exception:
            pass
    return b.decode("utf-16-le", errors="ignore"), "utf-16-le?"

for rel in TARGETS:
    p = os.path.join(ROOT, rel)
    if not os.path.exists(p):
        print("缺失", rel)
        continue
    t, enc = read_any(p)
    print("=" * 74)
    print("%s  (%d 字节, %s)" % (rel, os.path.getsize(p), enc))
    # 头部注释
    head = [ln.strip() for ln in t.splitlines()[:10] if ln.strip()]
    print("  头部:", " / ".join(head[:4])[:180])
    # 按钮 / 标题
    btns = re.findall(r"title='([^']{1,60})'", t)
    btns2 = re.findall(r'keyword=`([^`]{1,40})`', t)
    print("  按钮:", " | ".join(dict.fromkeys(btns))[:400])
    # 中文描述
    cn = re.findall(r'"([^"\n]{4,120})"', t)
    cn = [c for c in cn if re.search(r"[\u4e00-\u9fa5]", c)]
    uniq = list(dict.fromkeys(cn))
    print("  中文串共 %d 条，前 18:" % len(uniq))
    for c in uniq[:18]:
        print("     -", c[:110])
