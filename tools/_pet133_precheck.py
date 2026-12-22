import re, hashlib, os
D=r'D:\MabinogiPotato\data\db\pet'
def desc_ids(p):
    raw=open(p,'rb').read().decode('utf-16')
    return set(re.findall(r'<Pet ID = "(\d+)"', raw))
def block_ids(p):
    raw=open(p,'rb').read().decode('utf-16')
    return set(re.findall(r'<Pet ID = "(\d+)">', raw))
desc561=desc_ids(D+r'\PetRaceDesc.xml.bak_20261203_231744')
desc663=desc_ids(D+r'\PetRaceDesc.xml')
print('当前desc', len(desc663), '561版desc', len(desc561))
print('561版含33000-33101', len([i for i in desc561 if 33000<=int(i)<=33101]))
age=block_ids(D+r'\PetAgeTable.xml'); skill=block_ids(D+r'\PetSkillTable.xml')
print('age',len(age),'skill',len(skill))
print('age缺desc:', sorted(age-desc561)[:10], len(age-desc561))
print('skill缺desc:', sorted(skill-desc561)[:10], len(skill-desc561))
raw=open(D+r'\PetGenerationTable.xml','rb').read().decode('utf-16')
gen=set(re.findall(r'<Generation Pet_ID = "(\d+)"', raw))
print('gen缺desc:', sorted(gen-desc561)[:10], len(gen-desc561))
p=D+r'\PetRaceDesc.xml.bak_20261203_231744'
print('size', os.path.getsize(p), 'sha', hashlib.sha256(open(p,'rb').read()).hexdigest())
