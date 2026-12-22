# -*- coding: utf-8 -*-
import re
p = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\Race.xml"
txt = open(p, 'rb').read().decode('utf-8', errors='replace')
print("Race.xml 大小:", len(txt))
print("\n=== 搜 73020x / 7302xx 定义 ===")
found = False
for rid in list(range(730201, 730212)):
    m = re.search(r'<Race\b[^>]*?\bID\s*=\s*"%d"' % rid, txt)
    if m:
        s = m.start()
        seg = txt[s:s+400]
        found = True
        print(f"  {rid}: 存在 -> {seg[:260].replace(chr(10),' ').replace(chr(9),' ')}")
    else:
        print(f"  {rid}: 【无定义】")
if not found:
    print("  ---- 7302xx 完全没有定义 ----")
print("\n=== 搜 PetPartnerCharacter.xml 前 1500 字符 ===")
p2 = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\PetPartnerCharacter.xml"
print(open(p2,'rb').read().decode('utf-8', errors='replace')[:1500])