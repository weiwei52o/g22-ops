# -*- coding: utf-8 -*-
"""更新三通道 files.txt 的 470_SQ.pack sha 与 version.txt"""
import os, shutil, hashlib

NEW_SHA = 'df3864dcd4089e6635001742eeff0152d60731307654b83951cd8c673aebdf2f'
NEW_SIZE = '433534938'
NEW_VER = '1.5.57'
BASE = r'D:\g22\_newshop\server\_master'

for ch in ('Launcher', 'Launcher_dev', 'Launcher_pub'):
    fp = os.path.join(BASE, ch, 'files.txt')
    if not os.path.isfile(fp):
        print('跳过（不存在）', ch); continue
    raw = open(fp, 'rb').read()
    txt = raw.decode('utf-8')
    lines = txt.split('\n')
    hit = 0
    for i, ln in enumerate(lines):
        if ln.startswith('package/470_SQ.pack|'):
            parts = ln.split('|')
            old = parts[2]
            parts[1] = NEW_SIZE
            parts[2] = NEW_SHA
            lines[i] = '|'.join(parts)
            hit += 1
            print('%s 行%d: %s... -> %s' % (ch, i + 1, old[:12], NEW_SHA[:12]))
    if hit != 1:
        print('  !! %s 命中 %d 条，跳过写入' % (ch, hit)); continue
    # 备份
    bak = fp + '.bak_urlsbook_20261206'
    if not os.path.isfile(bak):
        shutil.copy2(fp, bak)
    new_txt = '\n'.join(lines)
    open(fp, 'wb').write(new_txt.encode('utf-8'))
    print('  写入 %d B (原 %d B)' % (os.path.getsize(fp), len(raw)))

    vp = os.path.join(BASE, ch, 'version.txt')
    if os.path.isfile(vp):
        oldv = open(vp, encoding='utf-8-sig').read().strip()
        vb = vp + '.bak_urlsbook_20261206'
        if not os.path.isfile(vb):
            shutil.copy2(vp, vb)
        open(vp, 'wb').write((NEW_VER + '\n').encode('utf-8'))
        print('  version %s -> %s' % (oldv, NEW_VER))
