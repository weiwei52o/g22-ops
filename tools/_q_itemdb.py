import re, collections
p=r"D:\g22\_newshop\server\publish\itemdb.xml"
t=open(p,encoding="utf-8",errors="ignore").read()
cards=re.findall(r'<Mabi_Item ID="(\d+)"[^>]*?XML="[^"]*?pet_cardid=&quot;([0-9_]+)&quot;[^"]*?"[^>]*?>', t)
print("带pet_cardid的物品数", len(cards))
pre=collections.Counter(c[1].rsplit("_",1)[0] for c in cards)
print("前缀分布:", pre.most_common(10))
# 按 classid 后缀找伙伴
pairs={c[1]:c[0] for c in cards}
for cls in ["730204","730205","730206","730207","730208","730209","730210","210002","490049"]:
    hit=[(v,k) for k,v in pairs.items() if k.endswith("_"+cls)]
    print(cls, hit[:3])