import re
p=r"D:\g22\server_yd\server\GameServer64_ch1\data\db\Pet\PetRaceDesc.xml"
raw=open(p,'rb').read()
txt=raw.decode('utf-16','ignore') if raw[:2]==b'\xff\xfe' else raw.decode('utf-8-sig','ignore')
for m in re.finditer(r'<Pet\b[^>]*>',txt):
    t=m.group(0)
    r=re.search(r'ID\s*=\s*"(\d+)"',t)
    if r and r.group(1) in {'202101','490312','730206'}:
        print("=== "+r.group(1)+" ===")
        print(t.strip()[:1200]); print()
