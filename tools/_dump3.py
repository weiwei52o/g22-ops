import re
t=open(r"D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml","rb").read().decode("utf-16")
pets=re.findall(r"<Pet\b[^>]*?/>",t)
want={"490312","202101","730206","730204","490098"}
for p in pets:
    m=re.search(r'ID\s*=\s*"(\d+)"',p)
    if m.group(1) in want:
        print("=== "+m.group(1)+" ===")
        print(p.strip())
        print()
