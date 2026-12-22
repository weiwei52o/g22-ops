import re, os

def read16(p):
    b = open(p, 'rb').read()
    return b[2:].decode('utf-16-le', 'ignore') if b[:2] == b'\xff\xfe' else b.decode('utf-8', 'ignore')

pdir = r'D:\g22\server_yd\server\LoginServer64\data\db\Pet'
age = read16(os.path.join(pdir, 'PetAgeTable.xml'))
desc = read16(os.path.join(pdir, 'PetRaceDesc.xml'))
gen = read16(os.path.join(pdir, 'PetGenerationTable.xml'))

age_ids = re.findall(r'<Pet\s+ID\s*=\s*"(\d+)"', age)
desc_ids = re.findall(r'<Pet\s+ID\s*=\s*"(\d+)"', desc)
gen_ids = re.findall(r'<Pet\s+ID\s*=\s*"(\d+)"', gen)

print('PetAgeTable <Pet> :', len(age_ids), '唯一', len(set(age_ids)))
print('PetRaceDesc <Pet> :', len(desc_ids), '唯一', len(set(desc_ids)))
print('PetGenerationTable <Pet>:', len(gen_ids), '唯一', len(set(gen_ids)))

s_age, s_desc = set(age_ids), set(desc_ids)
miss = sorted(s_age - s_desc)
print('\nPetAgeTable 有、PetRaceDesc 无:', len(miss))
print(miss[:40])
extra = sorted(s_desc - s_age)
print('PetRaceDesc 有、PetAgeTable 无:', len(extra))
print(extra[:20])
