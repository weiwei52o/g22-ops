import re
p=r"D:\g22\_newshop\server\publish\itemdb.xml"
t=open(p,encoding="utf-8",errors="ignore").read()
for iid in ["730204","730205","730209","730210","93881"]:
    m=re.search(r'<Mabi_Item ID="%s" .*?/>'%iid, t, re.S)
    if m:
        s=m.group(0)
        cat=re.search(r'Category="([^"]*)"',s)
        name=re.search(r'Text_Name0="([^"]*)"',s)
        xml=re.search(r'XML="([^"]*)"',s)
        print(iid,"|",cat.group(1) if cat else "","|",name.group(1) if name else "","|",(xml.group(1)[:120] if xml else ""))
    else:
        print(iid,"NOT FOUND")