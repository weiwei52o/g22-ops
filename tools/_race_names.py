# -*- coding: utf-8 -*-
import re
racexml = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\Race.xml"
rawr=open(racexml,"rb").read()
raws=rawr.decode("utf-16-le","ignore") if rawr[:2]==b"\xff\xfe" else rawr.decode("utf-8","ignore")

ids = ["169","260002","490067","191396","200001","110801","490234","430505","490236",
       "440507","440508","440511","440512","440513","200401","200402","200403","200404",
       "200802","200807","490105","490115","270701","270702","430512","490284",
       "490200","490208","490033","490126","490042","490044","490050","490068","490233",
       "490051","490069","490052","490070","490074","490104","640104","271401","271402","490063",
       "490078","490092","490083","490097","490206","490207","270703","270704",
       "201303","201305","201304","201306","490274","490275","470001","470003","490004","490005",
       "490006","490007","490010","490011"]

for tid in ids:
    m = re.search(r'<Race\s+ID="%s"(.*?)>' % tid, raws, re.S)
    if not m:
        print(f"{tid}: NOT FOUND"); continue
    attrs = m.group(1)
    # 取 Name 或 Text_Name0
    nm = re.search(r'Name="([^"]*)"', attrs)
    n0 = re.search(r'Text_Name0="([^"]*)"', attrs)
    n1 = re.search(r'Text_Name1="([^"]*)"', attrs)
    print(f"{tid}: Name={nm.group(1) if nm else '-'} | T0={n0.group(1) if n0 else '-'} | T1={n1.group(1) if n1 else '-'}")
