import re, os
p = r'D:\MabinogiPotato\Client.exe'
b = open(p, 'rb').read()
print('exe 大小', len(b))
for pat in [b'xml.race', b'xml.pet', b'xml.petname', b'xml.racename', b'xml.petcard', b'xml.petdesc', b'xml.petinfo']:
    idx = [m.start() for m in re.finditer(re.escape(pat), b)][:6]
    print(pat, len(idx), idx[:6])
    for i in idx[:3]:
        seg = b[i:i+40]
        print('    ', seg)
