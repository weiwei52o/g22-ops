import re
p=r"D:\g22\_newshop\server\publish\itemdb.xml"
txt=open(p,encoding="utf-8",errors="ignore").read()
# 按 Mabi_Item 分段
segs=re.split(r'(?=<Mabi_Item )', txt)
out=[]
for s in segs:
    m=re.match(r'<Mabi_Item ID="(\d+)"', s)
    if not m: continue
    pc=re.search(r'pet_cardid=&quot;([^&]+)&quot;', s)
    if not pc: continue
    nm=re.search(r'Text_Name0="([^"]*)"', s)
    out.append((m.group(1), pc.group(1), nm.group(1) if nm else ""))
print("含 pet_cardid 物品数:",len(out))
for a,b,c in out: print(f"  item {a:<9} {b:<18} {c}")
