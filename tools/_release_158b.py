# -*- coding: utf-8 -*-
"""1.5.58：改三通道清单 + version，然后用 pwsh 签名"""
import os, shutil, subprocess, hashlib

SHA = 'aa33afe82b44a9b42e6ea58dd8df27d276f9443ea456e8e7fe5c1d8640644c36'
SIZE = '433534938'
VER = '1.5.58'
BASE = r'D:\g22\_newshop\server\_master'
SIGN = r'D:\g22\_tools\launcher_signing\签名更新清单.ps1'

for ch in ('Launcher', 'Launcher_dev', 'Launcher_pub'):
    fp = os.path.join(BASE, ch, 'files.txt')
    if not os.path.isfile(fp):
        print('跳过(无清单)', ch); continue
    bak = fp + '.bak_previewfix_20261206'
    if not os.path.isfile(bak): shutil.copy2(fp, bak)
    txt = open(fp, 'rb').read().decode('utf-8')
    lines = txt.split('\n'); hit = 0
    for i, ln in enumerate(lines):
        if ln.startswith('package/470_SQ.pack|'):
            p = ln.split('|'); old = p[2][:12]
            p[1] = SIZE; p[2] = SHA
            lines[i] = '|'.join(p); hit += 1
            print('  %-13s 行%-4d %s -> %s' % (ch, i + 1, old, SHA[:12]))
    if hit != 1:
        print('  !! %s 命中 %d，跳过' % (ch, hit)); continue
    open(fp, 'wb').write('\n'.join(lines).encode('utf-8'))
    vp = os.path.join(BASE, ch, 'version.txt')
    if os.path.isfile(vp):
        vb = vp + '.bak_previewfix_20261206'
        if not os.path.isfile(vb): shutil.copy2(vp, vb)
        open(vp, 'wb').write((VER + '\n').encode('utf-8'))
        print('  %-13s version -> %s  size=%d sha=%s' % (ch, VER, os.path.getsize(fp),
              hashlib.sha256(open(fp, 'rb').read()).hexdigest()[:12]))

print('== 签名 ==')
for ch in ('Launcher', 'Launcher_dev', 'Launcher_pub'):
    fp = os.path.join(BASE, ch, 'files.txt')
    if not os.path.isfile(fp): continue
    r = subprocess.run(['pwsh', '-NoProfile', '-File', SIGN, '-Manifest', fp,
                        '-Version', VER, '-Write'], capture_output=True, text=True)
    print('---', ch, 'rc=', r.returncode)
    print((r.stdout or '').strip()[-600:])
    if r.returncode != 0:
        print('ERR:', (r.stderr or '')[:600])
