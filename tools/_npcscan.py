# -*- coding: utf-8 -*-
import re
p=r"D:\g22\_newshop\server\GameServer64_ch1\data\db\NPC.xml"
t=open(p,"rb").read().decode("utf-16")
print("len",len(t))
for m in re.finditer(r'<npcgroup\s+name="([^"]*)"\s+use="(\w+)"\s+event="([^"]*)"', t):
    if "attendance" in m.group(3).lower() or "login" in m.group(1).lower() or "attend" in m.group(1).lower():
        print(f"  name={m.group(1)}  use={m.group(2)}  event={m.group(3)}")
print("--- 所有 event 含 attendance 的组 ---")
for m in re.finditer(r'<npcgroup\s+name="([^"]*)"[^>]*event="([^"]*)"[^>]*>', t):
    if "attendance" in m.group(2).lower():
        print("  ", m.group(0)[:180])
