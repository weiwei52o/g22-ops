# -*- coding: utf-8 -*-
import re, html
itemdb = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml"
racexml = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\Race.xml"
raw = open(itemdb,"rb").read().decode("utf-8-sig","ignore")

targets = ["91730","93730","91375","91376","91736","91997","91438","91439","93851","94015","94039","94066","94068","94127","94156"]
for t in targets:
    m = re.search(r'<Mabi_Item\s+ID="%s"([^>]*?)/>' % t, raw)
    if not m: print(f"{t}: item NOT FOUND"); continue
    at=m.group(1)
    x=re.search(r'XML="([^"]*)"',at)
    xx=html.unescape(x.group(1)) if x else ""
    p=re.search(r'pet_cardid="([^"]*)"',xx)
    n0=re.search(r'Text_Name0="([^"]*)"',at)
    print(f"{t}: pet_cardid={p.group(1) if p else 'NONE'} | {n0.group(1) if n0 else ''}")

print("\n=== Race.xml 中 Hades / Thunder / 双人相关 ===")
rawr=open(racexml,"rb").read()
raws=rawr.decode("utf-16-le","ignore") if rawr[:2]==b"\xff\xfe" else rawr.decode("utf-8","ignore")
for m in re.finditer(r'<Race\s+ID="(\d+)"[^>]*Name="([^"]*)"', raws):
    rid, nm = m.group(1), m.group(2)
    if re.search(r'Hades|hunder|Dragon|Drago', nm, re.I):
        print(f"  {rid} {nm}")
