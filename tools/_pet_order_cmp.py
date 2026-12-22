import re
ours=[m for m in re.findall(r'<Pet ID = "(\d+)"', open(r'D:\g22\_tools\_pet561.xml','rb').read().decode('utf-16'))]
age=re.findall(r'<Pet ID = "(\d+)"', open(r'D:\MabinogiPotato\data\db\pet\PetAgeTable.xml','rb').read().decode('utf-16'))
print('数量', len(ours), len(age))
print('顺序完全一致', ours==age)
diff=[(i,a,b) for i,(a,b) in enumerate(zip(ours,age)) if a!=b][:10]
print('首个差异', diff)
