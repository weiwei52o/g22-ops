import os, re, difflib
d = r'D:\g22\_extract_g22srv_full\server\LoginServer64\data\db\Pet'
def load(f):
    raw = open(os.path.join(d, f), 'rb').read()
    return raw[2:].decode('utf-16-le','ignore') if raw[:2]==b'\xff\xfe' else raw.decode('utf-8','ignore')
def block(t, pid):
    m = re.search(r'<Pet\s+(?:ID|id)\s*=\s*"%s"[^>]*>' % pid, t)
    if not m: return None
    i = m.start()
    j = t.find('</Pet>', i)
    return t[i:j+6]
for f in ('PetAgeTable.xml','PetSkillTable.xml','PetGenerationTable.xml','PetRebirthTable.xml'):
    t = load(f)
    a = block(t,'490113'); b = block(t,'490114')
    print('===', f, 'len490113', len(a) if a else None, 'len490114', len(b) if b else None)
    if a and b:
        # 比较元素计数
        for tag in set(re.findall(r'<(\w+)', a+b)):
            ca, cb = a.count('<'+tag), b.count('<'+tag)
            if ca != cb: print('   标签数差异', tag, ca, cb)
        da, db = re.findall(r'(\w+)\s*=\s*"', a), re.findall(r'(\w+)\s*=\s*"', b)
        print('   属性数', len(da), len(db), '| 仅在490113:', sorted(set(da)-set(db)), '| 仅在490114:', sorted(set(db)-set(da)))
