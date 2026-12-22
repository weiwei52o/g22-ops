import os
p = r'D:\MabinogiPotato\data\local\xml\ItemDB.china.txt'
if not os.path.exists(p):
    cand = [f for f in os.listdir(r'D:\MabinogiPotato\data\local\xml') if f.lower() == 'itemdb.china.txt']
    p = os.path.join(r'D:\MabinogiPotato\data\local\xml', cand[0]) if cand else None
b = open(p, 'rb').read()
t = b.decode('utf-16') if b[:2] == b'\xff\xfe' else b.decode('utf-8-sig', errors='ignore')
m = {}
for ln in t.split('\n'):
    if '\t' in ln:
        k, v = ln.split('\t', 1)
        if k.strip().isdigit(): m[k.strip()] = v.strip()
for k in ['200101', '200001', '490344', '730201']:
    print(k, repr(m.get(k)))
print('文件', os.path.basename(p), len(b), '键数', len(m))
