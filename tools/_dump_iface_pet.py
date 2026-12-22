import os
p = r'D:\MabinogiPotato\data\local\code\interface.china.txt'
b = open(p, 'rb').read()
t = b.decode('utf-16') if b[:2] == b'\xff\xfe' else b.decode('utf-8-sig', errors='ignore')
n = 0
for ln in t.split('\n'):
    k = ln.split('\t')[0].lower()
    if 'pet' in k and ('tooltip' in k or 'name' in k or 'race' in k or 'new' in k):
        print(repr(ln.strip()[:110])); n += 1
print('命中', n)
