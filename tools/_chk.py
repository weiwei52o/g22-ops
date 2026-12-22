import re
t=open(r"D:\MabinogiPotato\data\db\pet\PetGenerationTable.xml","rb").read().decode("utf-16")
ids=re.findall(r'<Generation Pet_ID = "(\d+)"',t)
print("7302 段残留:",sorted(set(i for i in ids if i.startswith("7302"))))
print("总条目",len(ids))
