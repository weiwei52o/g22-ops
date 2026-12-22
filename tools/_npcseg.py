# -*- coding: utf-8 -*-
p=r"D:\g22\_newshop\server\GameServer64_ch1\data\db\NPC.xml"
raw=open(p,"rb").read()
t=raw.decode("utf-16")
i=t.find('caravanjoe_DailyLoginEvent2014')
print("pos",i,"total",len(t))
print(repr(t[i-120:i+300]))
print("\n--- 该 npcgroup 段落前 600 字符 ---")
print(t[i-600:i])
