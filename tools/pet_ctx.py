import os, re
d = r'D:\g22\_extract_g22srv_full\server\LoginServer64\data\db\Pet'
def load(f):
    raw = open(os.path.join(d, f), 'rb').read()
    return raw[2:].decode('utf-16-le') if raw[:2]==b'\xff\xfe' else raw.decode('utf-8','ignore')
for f in ('PetAgeTable.xml','PetColorSet.xml'):
    t = load(f)
    for pid in ('490114','490113'):
        i = t.find(pid)
        print('---', f, pid, 'pos', i)
        if i>0:
            print(t[max(0,i-260):i+180].replace('\r','')[:460])
        else:
            print('  未出现')
