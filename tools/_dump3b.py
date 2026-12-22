import re
p=r"D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml"
raw=open(p,'rb').read()
txt=raw.decode('utf-16','ignore') if raw[:2]==b'\xff\xfe' else raw.decode('utf-8-sig','ignore')
want={'202101','490312','730206'}
for m in re.finditer(r'<Pet\b[^>]*/>',txt):
    tag=m.group(0)
    r=re.search(r'Pet_ID\s*=\s*"(\d+)"',tag)
    if r and r.group(1) in want:
        print("=== Pet_ID "+r.group(1)+" ===")
        print(tag)
        print()
