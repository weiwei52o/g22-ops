import re,collections
t=open(r"D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml","rb").read().decode("utf-16")
pets=re.findall(r"<Pet\b[^>]*?/>",t)
def a(s,n):
    m=re.search(n+r'\s*=\s*"([^"]*)"',s)
    return m.group(1) if m else ""
c=collections.Counter(a(p,"ShowType") for p in pets)
print("ShowType 分布(空=没有该属性):",dict(c))
st2=[a(p,"ID") for p in pets if a(p,"ShowType")=="2"]
print("ShowType=2 共",len(st2))
nb=[]
for p in pets:
    if a(p,"ShowType")=="2":
        nb.append((a(p,"ID"),a(p,"position_index"),a(p,"Type_shape"),a(p,"RebirthType")))
for x in nb[:25]: print("  ",x)
print("伙伴730xxx 的 ShowType:",[(a(p,"ID"),a(p,"ShowType")) for p in pets if a(p,"ID").startswith("7302")][:10])
