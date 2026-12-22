import re

p = r'D:\g22\server_yd\server\LoginServer64\data\db\Pet\PetRaceDesc.xml'
b = open(p, 'rb').read()
assert b[:2] == b'\xff\xfe'
t = b[2:].decode('utf-16-le')

bad = ['490393','500008','490394','490397','490398','491005']
for bid in bad:
    m = re.search(r'<Pet\s+ID\s*=\s*"%s"[^>]*>' % bid, t)
    if m:
        s = m.group(0)
        name = re.search(r'Name\s*=\s*"([^"]*)"', s)
        print(f'{bid}: {s[:300]}')
        print(f'   Name = {name.group(1) if name else "?"}')
    else:
        print(f'{bid}: 未找到')
    print()
