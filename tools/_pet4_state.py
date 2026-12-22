import re, subprocess, sys
sys.path.insert(0,r'D:\g22\_tools')
def blocks_pet(path):
    raw=open(path,'rb').read().decode('utf-16')
    return set(re.findall(r'<Pet ID = "(\d+)">', raw))
def gen_ids(path):
    raw=open(path,'rb').read().decode('utf-16')
    return set(re.findall(r'<Generation Pet_ID = "(\d+)"', raw))

D=r'D:\MabinogiPotato\data\db\pet'
for f in ('PetAgeTable.xml','PetSkillTable.xml'):
    s=blocks_pet(D+'\\'+f)
    print(f, 'data条数', len(s), '含33000-33101', len([i for i in s if 33000<=int(i)<=33101]))
g=gen_ids(D+r'\PetGenerationTable.xml')
print('PetGenerationTable 行', len(g), '含空壳', len([i for i in g if 33000<=int(i)<=33101]))
