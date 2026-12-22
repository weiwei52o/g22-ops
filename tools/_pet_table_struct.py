import re,os
base=r'D:\MabinogiPotato\data\db\pet'
for n in ('PetAgeTable.xml','PetSkillTable.xml','PetGenerationTable.xml'):
    raw=open(os.path.join(base,n),'rb').read().decode('utf-16')
    tags=re.findall(r'<(\w+)\s', raw)
    from collections import Counter
    print(n, len(raw), Counter(tags).most_common(4))
    print('   head', raw[200:480].replace('\r','').replace('\n','|'))
