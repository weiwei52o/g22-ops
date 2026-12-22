# -*- coding: utf-8 -*-
import re
racexml = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\Race.xml"
rawr=open(racexml,"rb").read()
raws=rawr.decode("utf-16-le","ignore") if rawr[:2]==b"\xff\xfe" else rawr.decode("utf-8","ignore")
pat = re.compile(r'Lightning|Drake|Wyvern|Hades|Twin|Double|Thunder|Death', re.I)
cnt=0
for m in re.finditer(r'<Race\s+([^>]*)>', raws):
    attrs=m.group(1)
    nm=re.search(r'Name="([^"]*)"', attrs)
    rid=re.search(r'ID="(\d+)"', attrs)
    if nm and pat.search(nm.group(1)):
        print(f"  {rid.group(1) if rid else '?'} {nm.group(1)}")
        cnt+=1
        if cnt>80: break
print("命中:", cnt)
