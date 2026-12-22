import os
p = r'D:\MabinogiPotato\data\local\code\interface.china.txt'
b = open(p, 'rb').read()
t = b.decode('utf-16') if b[:2] == b'\xff\xfe' else b.decode('utf-8-sig', errors='ignore')
for ln in t.split('\n'):
    if '宠物' in ln and ('角色' in ln or '种族' in ln or '创建' in ln):
        print(repr(ln.strip()[:110]))
