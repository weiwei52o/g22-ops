# -*- coding: utf-8 -*-
"""定位 6 个商业 NPC：NPCScriptLink 里的 npc name → NPC.xml 的 region/坐标。"""
import re

LINK = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\NPCScriptLink_KOR.xml"
NPCX = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\NPC.xml"

TARGETS = [
    "itemnpc/vippanel.mint", "itemnpc/gmpanel.mint", "itemnpc/moneypanel.mint",
    "itemnpc/saodang.mint", "blackmarket.mint", "xinshou.mint",
    "shangdian.mint", "jinjienpc.mint",
]

link = open(LINK, "rb").read().decode("utf-16-le", errors="ignore")
names = {}
for m in re.finditer(r'<npc name="([^"]+)" script="data/script/Zhengzong/([^"]+)"', link):
    nm, sc = m.group(1), m.group(2)
    for t in TARGETS:
        if sc.lower() == t.lower():
            names.setdefault(t, []).append(nm)

print("=== 脚本 → NPC name 映射 ===")
for t in TARGETS:
    print("  %-26s -> %s" % (t, names.get(t, "无")))

npcx = open(NPCX, "rb").read().decode("utf-16-le", errors="ignore")
print("\n=== NPC.xml 中这些 name 的实体 ===")
allnames = set()
for v in names.values():
    allnames.update(v)
for nm in sorted(allnames):
    hits = re.findall(r'<npc[^>]*name="%s"[^>]*>' % re.escape(nm), npcx)
    if not hits:
        # 名字可能出现在 pos/npcgroup 结构里，退化为搜字符串
        cnt = npcx.count('name="%s"' % nm)
        print("  %-18s NPC节点0（name 出现 %d 次）" % (nm, cnt))
        continue
    for h in hits[:3]:
        rg = re.search(r'region="(\d+)"', h)
        px = re.search(r'x="([^"]+)"', h)
        py = re.search(r'y="([^"]+)"', h)
        print("  %-18s region=%s x=%s y=%s" % (nm, rg.group(1) if rg else "?", px.group(1) if px else "?", py.group(1) if py else "?"))
