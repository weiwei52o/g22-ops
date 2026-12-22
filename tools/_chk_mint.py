import re, os
p = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml"
raw = open(p,'rb').read()
text = raw[3:].decode('utf-8') if raw[:3]==b'\xef\xbb\xbf' else raw.decode('utf-8', errors='replace')

# 抓 93757 的完整块
m = re.search(r'<Mabi_Item ID="93757".*?</Mabi_Item>', text, re.S)
print("=== 93757 块 ===")
print(m.group(0)[:1200] if m else "未找到")

# 统计 Mint 属性
mints = re.findall(r'<Mabi_Item ID="(\d+)"[^>]*?Mint="([^"]*)"', text)
print("\n带 Mint 属性的物品数:", len(mints))
for i,(iid,mi) in enumerate(mints[:10]):
    print(" ", iid, "->", mi[:80])
