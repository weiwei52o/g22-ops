import re, collections
p=r"D:\g22\_newshop\server\publish\itemdb.xml"
txt=open(p,encoding="utf-8",errors="ignore").read()
items=re.findall(r"<Mabi_Item ID=\"(\d+)\".*?(?=<Mabi_Item ID=|\Z)", txt, re.S)
pref=collections.Counter()
pairs=[]
for seg in items:
    m=re.search(r'ID="(\d+)"',seg)
    pc=re.search(r'pet_cardid="([^"]+)"',seg)
    if not pc: continue
    v=pc.group(1).strip()
    parts=v.split("_")
    key="_".join(parts[:2]) if len(parts)>=2 else v
    pref[key]+=1
    pairs.append((m.group(1),v))
print("总含pet_cardid物品:",len(pairs))
for k,c in pref.most_common(): print(f"  {k}_*  -> {c}")
print("--- 73伙伴相关 ---")
for iid,v in pairs:
    if v.split("_")[-1].startswith("73"): print(f"  item {iid} -> {v}")
