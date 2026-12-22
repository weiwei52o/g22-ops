# -*- coding: utf-8 -*-
p = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\Race.xml"
txt = open(p, 'rb').read().decode('utf-8', errors='replace')
print("=== 头 900 字符 ===")
print(txt[:900])
print("\n=== 找 730201 原始出现位置 ===")
i = txt.find('730201')
print("position:", i)
if i>=0:
    print(repr(txt[max(0,i-400):i+300]))
print("\n=== 标签名统计 TOP10 ===")
import re, collections
c = collections.Counter(m.group(1) for m in re.finditer(r'<([A-Za-z_][\w\-\.]*)', txt))
print(c.most_common(12))