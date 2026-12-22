import os
base = r'D:\MabinogiPotato\data\local\xml'
targets = ['生成新的宠物角色', '请创建新的宠物', '种族选择', '基本顺序']
for f in os.listdir(base):
    if not f.lower().endswith('.txt'): continue
    p = os.path.join(base, f)
    b = open(p, 'rb').read()
    try:
        t = b.decode('utf-16') if b[:2] == b'\xff\xfe' else b.decode('utf-8-sig', errors='ignore')
    except Exception:
        continue
    for tg in targets:
        if tg in t:
            for ln in t.split('\n'):
                if tg in ln:
                    print(f, '|', repr(ln.strip()[:90]))
