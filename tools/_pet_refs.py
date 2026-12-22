import re, os
ids=['33000','33001','33050','33101','490246','490004','490273','730203','640105']
base=r'D:\MabinogiPotato\data\db\pet'
for name in ('PetGenerationTable.xml','PetAgeTable.xml','PetSkillTable.xml'):
    raw=open(os.path.join(base,name),'rb').read().decode('utf-16','ignore')
    hits={i: len(re.findall('"%s"'%i, raw)) for i in ids}
    print(name, hits)
    print('  head', raw[:60].replace('\n','|'))
