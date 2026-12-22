# -*- coding: utf-8 -*-
import os, re
BASE = r'D:\g22\_newshop\server\GameServer64_ch1\data'
# 1) data 下 xml/txt 里同行同时含 5000 与 exp
print('=== data xml/txt 中 5000+exp 同行（前30条）===')
cnt=0
for dirpath, dirs, files in os.walk(BASE):
    if 'script' in dirpath.split(os.sep): continue
    for fn in files:
        if not fn.lower().endswith(('.xml','.txt','.data','.ini')): continue
        p=os.path.join(dirpath,fn)
        try: raw=open(p,'rb').read()
        except Exception: continue
        txt=None
        for enc in ('utf-16','utf-8'):
            try:
                c=raw.decode(enc)
                if enc=='utf-8' and '\x00' in c[:40]: continue
                txt=c; break
            except Exception: continue
        if txt is None: continue
        for i,l in enumerate(txt.splitlines(),1):
            low=l.lower()
            if '5000' in low and 'exp' in low and len(l)<300:
                print('%s:%d| %s' % (p.replace(BASE,'..'), i, l.strip()[:180]))
                cnt+=1
                if cnt>=30: break
        if cnt>=30: break
    if cnt>=30: break
print()
# 2) mint 中 '5000' 附近 60 字符内含 Exp
print('=== mint 中 5000 与 Exp 距离<60 ===')
script_root=os.path.join(BASE,'script')
out=[]
for dirpath, dirs, files in os.walk(script_root):
    for fn in files:
        if not fn.lower().endswith('.mint'): continue
        p=os.path.join(dirpath,fn)
        raw=open(p,'rb').read()
        txt=None
        for enc in ('utf-16','utf-8'):
            try:
                c=raw.decode(enc)
                if enc=='utf-8' and '\x00' in c[:40]: continue
                txt=c; break
            except Exception: continue
        if txt is None: continue
        for m in re.finditer(r'5000', txt):
            seg=txt[max(0,m.start()-60):m.end()+60]
            if 'Exp' in seg or 'exp' in seg:
                out.append((p.replace(script_root,'..'), seg.replace('\n',' ')[:160]))
                break
print('命中文件数:', len(out))
for f,s in out[:40]:
    print('  %s  ||  %s' % (f, s))
print()
# 3) data/db 文件清单（只看 xml）
print('=== data/db 顶层 xml 文件 ===')
db=os.path.join(BASE,'db')
for fn in sorted(os.listdir(db)):
    if fn.lower().endswith('.xml'):
        print('  ', fn)
