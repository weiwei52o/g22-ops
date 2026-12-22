import re, collections
p=r"D:\g22\_newshop\server\publish\itemdb.xml"
txt=open(p,encoding="utf-8",errors="ignore").read()
print("文件长度",len(txt))
i=txt.find("pet_cardid")
print("首个 pet_cardid 位置",i)
print(repr(txt[max(0,i-300):i+300]))
print("pet_cardid 出现次数",txt.count("pet_cardid"))
print("Mabi_Item 次数",txt.count("<Mabi_Item"))
