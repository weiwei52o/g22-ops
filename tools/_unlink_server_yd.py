# -*- coding: utf-8 -*-
import os, shutil, re
D=r'D:\g22'
bk=r'D:\g22\_backups\unlink_server_yd_20261206_2125'
os.makedirs(bk, exist_ok=True)

# 需要处理的目录（排除日志/审计输出/编译产物/大参考目录）
roots=[os.path.join(D,'_newshop','server'), D]
extra=[os.path.join(D,'_tools'), os.path.join(D,'_audit')]
exts={'.bat','.ps1','.psm1','.cmd','.ini','.json','.xml','.txt','.reg','.sql','.config','.conf'}
skip_parts=('\\排行榜服务器代码\\','\\_logs\\','\\_backups\\','\\_origshop\\','\\_dist\\','\\_quarantine\\')

targets=[]
seen=set()
for base in roots:
    if base==D:
        files=[f for f in os.listdir(base) if os.path.isfile(os.path.join(base,f))]
        for f in files:
            p=os.path.join(base,f)
            if os.path.splitext(f)[1].lower() in exts and os.path.getsize(p)<2_000_000:
                targets.append(p)
    else:
        for dirpath,dirnames,filenames in os.walk(base):
            for f in filenames:
                p=os.path.join(dirpath,f)
                if os.path.splitext(f)[1].lower() in exts and os.path.getsize(p)<2_000_000:
                    if any(s in p for s in skip_parts): continue
                    targets.append(p)
for base in extra:
    for dirpath,dirnames,filenames in os.walk(base):
        for f in filenames:
            p=os.path.join(dirpath,f)
            if os.path.splitext(f)[1].lower() in exts and os.path.getsize(p)<2_000_000:
                targets.append(p)

targets=sorted(set(targets))
print('候选文件', len(targets))

OLD=b'D:\\g22\\server_yd\\server'
NEW=b'D:\\g22\\_newshop\\server'
OLD_ESC=b'D:\\\\g22\\\\server_yd\\\\server'
NEW_ESC=b'D:\\\\g22\\\\_newshop\\\\server'

changed=0
for p in targets:
    try:
        d=open(p,'rb').read()
    except Exception as e:
        print('READ FAIL',p,e); continue
    if OLD not in d and OLD_ESC not in d:
        continue
    n1=d.count(OLD); n2=d.count(OLD_ESC)
    # 备份
    rel=os.path.relpath(p,D)
    dst=os.path.join(bk,rel)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    shutil.copy2(p,dst)
    d=d.replace(OLD_ESC,NEW_ESC).replace(OLD,NEW)
    open(p,'wb').write(d)
    changed+=1
    print('  OK %-70s 单斜杠%d 双斜杠%d'%(rel,n1,n2))
print('已改文件数', changed)
