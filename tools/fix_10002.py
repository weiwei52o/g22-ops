# -*- coding: utf-8 -*-
"""把 CompensationTable 的 ID=10002（新手补偿）改为 1 倍；保留原编码(UTF-16LE)。"""
import io, re

PATHS = [
    r"D:\g22\_newshop\server\GameServer64_ch1\data\db\CompensationTable.xml",
    r"D:\g22\_newshop\server\GameServer64_house\data\db\CompensationTable.xml",
]

OLD = ('<CompensationDesc ID="10002" Item_Drop_Rate_Factor="4" Monster_Exp_Factor="3" '
       'Quest_Exp_Factor="2" Quest_Money_Factor="1" Arbeit_Exp_Factor="0" '
       'Arbeit_Money_Factor="0" Money_Drop_Factor="0" Repair_Rate_Factor="0" />')
NEW = ('<CompensationDesc ID="10002" Item_Drop_Rate_Factor="1" Monster_Exp_Factor="1" '
       'Quest_Exp_Factor="1" Quest_Money_Factor="1" Arbeit_Exp_Factor="0" '
       'Arbeit_Money_Factor="0" Money_Drop_Factor="0" Repair_Rate_Factor="0" />')

for p in PATHS:
    raw = open(p, "rb").read()
    txt = raw.decode("utf-16-le")
    if OLD not in txt:
        # 容错：用正则匹配该节点
        m = re.search(r'<CompensationDesc ID="10002"[^>]*/>', txt)
        print(p, "精确串未命中，节点为:", m.group(0)[:200] if m else "未找到")
        if not m:
            continue
        node = m.group(0)
        new_node = node
        for f, v in [("Item_Drop_Rate_Factor", "4"), ("Monster_Exp_Factor", "3"),
                     ("Quest_Exp_Factor", "2"), ("Quest_Money_Factor", "1")]:
            new_node = new_node.replace('%s="%s"' % (f, v), '%s="1"' % f)
        txt = txt.replace(node, new_node)
        open(p, "wb").write(txt.encode("utf-16-le"))
        print("已改(容错):", p)
    else:
        txt = txt.replace(OLD, NEW)
        open(p, "wb").write(txt.encode("utf-16-le"))
        print("已改:", p)

# 复核
import xml.etree.ElementTree as ET
for p in PATHS:
    raw = open(p, "rb").read()
    txt = raw.decode("utf-16-le")
    nodestr = re.search(r'<CompensationDesc ID="10002"[^>]*/>', txt).group(0)
    print("\n复核", p[-40:], "\n  ", nodestr)
