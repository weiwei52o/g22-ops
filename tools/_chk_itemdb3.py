# -*- coding: utf-8 -*-
import re
p = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml"
txt = open(p, 'rb').read().decode('utf-8')
print("=== 前 1200 字符 ===")
print(txt[:1200])
print("=== 搜 93881 附近 ===")
i = txt.find('93881')
print(repr(txt[max(0,i-300):i+400]) if i>=0 else "未找到 93881")