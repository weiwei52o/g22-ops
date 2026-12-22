# -*- coding: utf-8 -*-
import re, html
base = r"D:\g22\_backup\lemon_partner_fix_20261205"
itemdb = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml"
racexml = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\Race.xml"

raw = open(itemdb,"rb").read().decode("utf-8-sig","ignore")
pet_map={}
for m in re.finditer(r'<Mabi_Item\s+ID="(\d+)"([^>]*?)/>', raw):
    iid=m.group(1); at=m.group(2)
    x=re.search(r'XML="([^"]*)"',at)
    if not x: continue
    xx=html.unescape(x.group(1))
    p=re.search(r'pet_cardid="104_[0-9]+_(\d+)"',xx)
    if p: pet_map[iid]=int(p.group(1))

rawr=open(racexml,"rb").read()
raws=rawr.decode("utf-16-le","ignore") if rawr[:2]==b"\xff\xfe" else rawr.decode("utf-8","ignore")
races=set(int(x) for x in re.findall(r'<Race\s+ID="(\d+)"', raws))

pets=[]
for line in open(base+r"\petrace_all.tsv",encoding="utf-8"):
    line=line.rstrip("\n")
    if not line: continue
    a,b=line.split("\t",1); pets.append((int(a),b))
petset={r for r,_ in pets}

def norm(s):
    s=s.strip().replace(" ","").replace("\u3000","")
    m=re.match(r'^(?:宠物卡|伙伴卡|伙伴)\s*[\[【(](.+?)[\]】)]$',s)
    if m: s=m.group(1)
    s=s.replace("宠物卡","").replace("伙伴卡","").replace("伙伴","")
    return s.strip()

by_norm={}
for r,n in pets: by_norm.setdefault(norm(n),[]).append(r)

todo=[]
for line in open(base+r"\products_todo.tsv",encoding="utf-8"):
    line=line.rstrip("\n")
    if not line: continue
    a,b,c=line.split("\t"); todo.append((a,b,int(c)))

sql=[]
detail=[]
for sc,name,cls in todo:
    k=norm(name); hit=by_norm.get(k)
    if not hit: continue
    if len(hit)==1: continue
    # 多匹配：优先 pet_cardid
    rid=None; src=""
    pc=pet_map.get(str(cls))
    if pc and pc in hit and pc in races:
        rid=pc; src="petcardid"
    if rid is None:
        cand=[x for x in hit if x in races]
        if not cand: continue
        rid=min(cand); src="min"
    sql.append(f"UPDATE webshop.dbo.product SET classid={rid} WHERE salecode={sc} AND classid={cls};")
    detail.append((sc,name,cls,rid,src,hit))

with open(base+r"\switch_multi29.sql","w",encoding="utf-8",newline="\n") as f:
    f.write("BEGIN TRANSACTION;\n"+"\n".join(sql)+"\nCOMMIT;\n")
print(f"多匹配处理 {len(sql)} 条")
for d in detail: print(f"  {d[0]} {d[1]} ({d[2]}) -> {d[3]}  [{d[4]}]  候选={d[5]}")
print("\n已生成 switch_multi29.sql")
