import re,os
base=r'D:\MabinogiPotato\data\db\pet'
age=open(os.path.join(base,'PetAgeTable.xml'),'rb').read().decode('utf-16')
sk=open(os.path.join(base,'PetSkillTable.xml'),'rb').read().decode('utf-16')
age_ids=set(re.findall(r'<Pet ID = "(\d+)"', age))
sk_ids=set(re.findall(r'<Pet ID = "(\d+)"', sk))
ours=set(re.findall(r'<Pet ID = "(\d+)"', open(os.path.join(base,'PetRaceDesc.xml'),'rb').read().decode('utf-16')))
orig=set(re.findall(r'<Pet ID = "(\d+)"', open(r'D:\g22\_tools\_pk_petracedesc.xml','rb').read().decode('utf-16')))
print('年龄表宠物数',len(age_ids),'技能表',len(sk_ids),'我们的',len(ours),'原版',len(orig))
print('我们缺(年龄表有我们没有)', sorted(age_ids-ours)[:20], len(age_ids-ours))
print('我们多(我们有年龄表没有)', sorted(ours-age_ids)[:20], len(ours-age_ids))
print('原版-年龄表', sorted(orig-age_ids)[:8], len(orig-age_ids))
print('年龄表-原版', sorted(age_ids-orig)[:8], len(age_ids-orig))
