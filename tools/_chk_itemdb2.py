# -*- coding: utf-8 -*-
import re, io
p = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml"
raw = open(p, 'rb').read()
print("文件大小:", len(raw), "B")
try:
    txt = raw.decode('utf-8')
    enc = 'utf-8'
except:
    txt = raw.decode('utf-16')
    enc = 'utf-16'
print("编码:", enc)

targets = [91921, 91730, 94001, 210002, 370002, 205001, 490017,
           93753, 93754, 93757, 93880, 93882, 93883, 93967, 93881]
for tid in targets:
    # 匹配 ItemID="91921" 或 ID="91921"
    m = re.search(r'<Item\b[^>]*\bID\s*=\s*"%d"[^>]*>' % tid, txt)
    if not m:
        print(f"  ID={tid}: 不存在")
        continue
    tag = m.group(0)
    cat = re.search(r'Category\s*=\s*"([^"]*)"', tag)
    name = re.search(r'Text_Name1\s*=\s*"([^"]*)"', tag)
    xmlf = re.search(r'XML\s*=\s*"([^"]*)"', tag)
    print(f"  ID={tid}: Cat={cat.group(1) if cat else '-'}  Name={name.group(1) if name else '-'}  XML={(xmlf.group(1)[:120] if xmlf else '-')}")