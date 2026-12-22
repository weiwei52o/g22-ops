import re, io, sys

def read16(p):
    b = open(p,'rb').read()
    if b[:2] == b'\xff\xfe':
        return b[2:].decode('utf-16-le', 'ignore')
    return b.decode('utf-8', 'ignore')

pet_path = r'D:\g22\server_yd\server\LoginServer64\data\db\Pet\PetRaceDesc.xml'
race_old = r'D:\g22\server_yd\server\LoginServer64\data\db\Race.xml'
race_new = r'D:\g22\server_yd\server\GameServer64_ch1\data\db\Race.xml'

pt = read16(pet_path)
pets = re.findall(r'<Pet\s+ID\s*=\s*"(\d+)"', pt)
print('PetRaceDesc <Pet> 总数:', len(pets))

for label, rp in (('LoginServer(旧 2024-05)', race_old), ('ch1(新 2024-08)', race_new)):
    rt = read16(rp)
    # Race.xml 里可能的 id 属性
    ids = set(re.findall(r'ID\s*=\s*"(\d+)"', rt))
    print(f'\n[{label}] Race.xml 提取 ID 数: {len(ids)}')
    missing = [p for p in pets if p not in ids]
    print('  PetRaceDesc 中缺失的 ID 数:', len(missing))
    print('  前 25 个缺失:', missing[:25])
