import re, os, shutil, time, hashlib

root = r'D:\g22\server_yd\server'
servers = ['GameServer64_ch1', 'LoginServer64', 'GameServer64_house', 'AuctionServer', 'Coordinator64']
drop = ['490353']

def read16(p):
    b = open(p, 'rb').read()
    had = b[:2] == b'\xff\xfe'
    return had, (b[2:] if had else b)

written = {}
for srv in servers:
    p = os.path.join(root, srv, 'data', 'db', 'Pet', 'PetRaceDesc.xml')
    if not os.path.exists(p):
        print(f'{srv}: 不存在'); continue
    had, raw = read16(p)
    t = raw.decode('utf-16-le', 'ignore')
    n_all = 0
    for d in drop:
        pat = re.compile(r'[ \t]*<Pet\s+ID\s*=\s*"%s"[^>]*?/>\s*\r?\n?' % d, re.S)
        t, n = pat.subn('', t)
        if n == 0:
            pat2 = re.compile(r'[ \t]*<Pet\s+ID\s*=\s*"%s".*?</Pet>\s*\r?\n?' % d, re.S)
            t, n = pat2.subn('', t)
        n_all += n
    if n_all:
        shutil.copy2(p, p + '.bak_drop490353_' + time.strftime('%H%M%S'))
        out = t.encode('utf-16-le')
        with open(p, 'wb') as f:
            if had: f.write(b'\xff\xfe')
            f.write(out)
        left = len(re.findall(r'<Pet\s+ID\s*=\s*"(\d+)"', t))
        print(f'{srv}: 删除 {n_all}, 剩 {left} 条, {os.path.getsize(p)} B')
    else:
        print(f'{srv}: 未含 490353')

# 最终校验：PetRaceDesc ⊆ PetAgeTable
age = read16(os.path.join(root, 'LoginServer64', 'data', 'db', 'Pet', 'PetAgeTable.xml'))[1].decode('utf-16-le','ignore')
desc = read16(os.path.join(root, 'LoginServer64', 'data', 'db', 'Pet', 'PetRaceDesc.xml'))[1].decode('utf-16-le','ignore')
a = set(re.findall(r'<Pet\s+ID\s*=\s*"(\d+)"', age))
d = set(re.findall(r'<Pet\s+ID\s*=\s*"(\d+)"', desc))
print('\n最终: PetRaceDesc', len(d), '条; 不在 PetAgeTable 的:', sorted(d - a))
