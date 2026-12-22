import os
t1 = '生成新的宠物角色'.encode('utf-8'); t1u = '生成新的宠物角色'.encode('utf-16-le')
t2 = '种族选择'.encode('utf-8'); t2u = '种族选择'.encode('utf-16-le')
root = r'D:\MabinogiPotato\data'
n = 0
for dp, dn, fn in os.walk(root):
    for f in fn:
        p = os.path.join(dp, f)
        try:
            if os.path.getsize(p) > 60 * 1024 * 1024: continue
            b = open(p, 'rb').read()
        except Exception:
            continue
        for tg, name in ((t1, 'title-utf8'), (t1u, 'title-utf16'), (t2, 'race-utf8'), (t2u, 'race-utf16')):
            if tg in b:
                print(name, os.path.relpath(p, root))
                n += 1
                break
print('命中', n)
