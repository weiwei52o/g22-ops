import re
p = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml"
raw = open(p, "rb").read()
txt = raw.decode("utf-8-sig", "ignore")
for t in ["93881","93754","94132","94135"]:
    m = re.search(r'<Mabi_Item\s+ID="%s"[^>]*?/?>' % t, txt)
    print("="*20, t, "="*20)
    print(m.group(0)[:2000] if m else "NOT FOUND")
    print()
