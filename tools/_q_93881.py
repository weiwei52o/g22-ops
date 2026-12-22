import re
p=r"D:\g22\_newshop\server\publish\itemdb.xml"
txt=open(p,encoding="utf-8",errors="ignore").read()
segs=re.split(r'(?=<Mabi_Item )', txt)
want={"93881","93882","93883","93880","93967"}
for s in segs:
    m=re.match(r'<Mabi_Item ID="(\d+)"', s)
    if not m or m.group(1) not in want: continue
    head=s[:s.find(">")+1]
    fields=dict(re.findall(r'(\w+)="([^"]*)"', head))
    print(m.group(1), "|", fields.get("Text_Name0"), "|", fields.get("Text_Name1"), "|", fields.get("Text_Desc1"), "|", fields.get("Category"), "|", fields.get("Price_Buy"))
