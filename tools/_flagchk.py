import re
t=open(r"D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml","rb").read().decode("utf-16")
pets=re.findall(r"<Pet\b[^>]*?/>",t)
def a(s,n):
    m=re.search(n+r'\s*=\s*"([^"]*)"',s)
    return m.group(1) if m else ""
both=[]
notq=0;noth=0
for p in pets:
    q=a(p,"IsPetQuestEnable"); h=a(p,"IsPetHouseEnable"); sh=a(p,"Type_shape")
    if q!="True": notq+=1
    if h!="True": noth+=1
    if q!="True" and h!="True" and sh!="0":
        both.append((a(p,"ID"),sh,q,h))
print("IsPetQuestEnable!=True:",notq," IsPetHouseEnable!=True:",noth)
print("两个都False且不是伙伴(shape!=0)的:",len(both))
for b in both[:40]: print("  ",b)
