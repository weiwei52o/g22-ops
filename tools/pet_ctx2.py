import os, re
d = r'D:\g22\_extract_g22srv_full\server\LoginServer64\data\db\Pet'
def load(f):
    raw = open(os.path.join(d, f), 'rb').read()
    return raw[2:].decode('utf-16-le','ignore') if raw[:2]==b'\xff\xfe' else raw.decode('utf-8','ignore')
for f in ('PetGenerationTable.xml','PetRebirthTable.xml'):
    t = load(f)
    print('===', f, '首 300 字符:', t[:300].replace('\r','').replace('\n','|'))
    for pid in ('490114','490113'):
        i = t.find(pid)
        print(' --', pid, 'pos', i)
        if i > 0:
            print(t[max(0,i-200):i+260].replace('\r','').replace('\n','|'))
