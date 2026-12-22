import re
p=r"D:\g22\_newshop\server\publish\itemdb.xml"
t=open(p,encoding="utf-8",errors="ignore").read()
cards=re.findall(r'<Mabi_Item ID="(\d+)"[^>]*?XML="[^"]*?pet_cardid=&quot;([0-9_]+)&quot;[^"]*?"', t)
print("伙伴卡物品清单(物品ID -> pet_cardid):")
for i,c in sorted(cards, key=lambda x:x[1]):
    print(" ", i, c)