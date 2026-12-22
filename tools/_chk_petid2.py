import re, io
p = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml"
raw = open(p, "rb").read()
print("size:", len(raw), "head:", raw[:8])
txt = raw.decode("utf-8", "ignore")
targets = ["93754","93753","93757","93850","94132","94135","93881","93882","93883","93967","93880"]
for t in targets:
    m = re.search(r'<Mabi_Item\s+ID="%s"[^>]*/>' % t, txt)
    if not m:
        m = re.search(r'<Mabi_Item\s+ID="%s".*?</Mabi_Item>' % t, txt, re.S)
    if m:
        blk = m.group(0)
        pet = re.search(r'pet_cardid="([^"]*)"', blk)
        nm = re.search(r'Text_Name_Eng="([^"]*)"', blk)
        nm2 = re.search(r'Name="([^"]*)"', blk)
        cat = re.search(r'Category="([^"]*)"', blk)
        print(f"{t}: pet_cardid={pet.group(1) if pet else 'NONE'} | name={nm.group(1) if nm else (nm2.group(1) if nm2 else '?')} | cat={cat.group(1) if cat else '?'}")
    else:
        print(f"{t}: NOT FOUND")
