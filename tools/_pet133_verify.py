import os, hashlib
L=r'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt'
D=r'D:\MabinogiPotato'
W=r'D:\g22\_newshop\server\wwwroot\web\updates'
want={}
for ln in open(L,'rb').read().decode('utf-8-sig').split('\r\n'):
    if ln.startswith('data/db/pet/'):
        parts=ln.split('|')
        want[parts[0]]=(int(parts[1]), parts[2])
for k,(sz,sha) in want.items():
    p=os.path.join(D, k.replace('/', '\\'))
    up=os.path.join(W, k.replace('/', '\\'))
    a=os.path.getsize(p) if os.path.exists(p) else None
    b=hashlib.sha256(open(p,'rb').read()).hexdigest() if a else ''
    c=os.path.exists(up)
    print(k, '清单', sz, sha[:8], '| 客户端', a, (b[:8] if b else ''),
          '一致' if (a==sz and b==sha) else '不一致', '| 线上镜像', '有' if c else '无')
