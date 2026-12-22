# -*- coding: utf-8 -*-
"""1.5.58 发版：重算 chunks + 推送 pack/chunks + 改清单版本 + 三通道签名"""
import os, shutil, hashlib, time

SRC = r'D:\MabinogiPotato\package\470_SQ.pack'
MASTER = r'D:\g22\_newshop\server\_master'
WEB = r'D:\g22\_newshop\server\wwwroot\web'
M_PKG = os.path.join(MASTER, 'updates', 'package')
W_PKG = os.path.join(WEB, 'updates', 'package')
VER = '1.5.58'

def sha256(p):
    h = hashlib.sha256()
    with open(p, 'rb') as f:
        for b in iter(lambda: f.read(1 << 22), b''):
            h.update(b)
    return h.hexdigest()

print('== 1) pack ==')
size = os.path.getsize(SRC); sh = sha256(SRC)
print('size=%d sha=%s' % (size, sh))

print('== 2) chunks ==')
out = os.path.join(M_PKG, '470_SQ.pack.chunks')
BS = 1048576
t0 = time.time(); off = 0; n = 0
with open(SRC, 'rb') as f, open(out, 'w', encoding='utf-8', newline='\n') as w:
    while True:
        b = f.read(BS)
        if not b: break
        w.write('%d %d %s\n' % (off, len(b), hashlib.md5(b).hexdigest()))
        off += len(b); n += 1
print('blocks=%d size=%d chunks=%d B %.1fs' % (n, off, os.path.getsize(out), time.time() - t0))

print('== 3) 推送 ==')
for dst in (os.path.join(M_PKG, '470_SQ.pack'), os.path.join(W_PKG, '470_SQ.pack'),
            os.path.join(W_PKG, '470_SQ.pack.chunks')):
    shutil.copy2(SRC if dst.endswith('.pack') else out, dst)
    print('  ', dst, os.path.getsize(dst))

print('== 4) 清单 ==')
for ch in ('Launcher', 'Launcher_dev', 'Launcher_pub'):
    fp = os.path.join(MASTER, ch, 'files.txt')
    if not os.path.isfile(fp):
        print('  跳过(无)', ch); continue
    bak = fp + '.bak_previewfix_20261206'
    if not os.path.isfile(bak): shutil.copy2(fp, bak)
    txt = open(fp, 'rb').read().decode('utf-8')
    lines = txt.split('\n'); hit = 0
    for i, ln in enumerate(lines):
        if ln.startswith('package/470_SQ.pack|'):
            p = ln.split('|'); old = p[2][:12]
            p[1] = str(size); p[2] = sh
            lines[i] = '|'.join(p); hit += 1
            print('   %-13s 行%d %s... -> %s' % (ch, i + 1, old, sh[:12]))
    if hit != 1:
        raise SystemExit('!! %s 命中 %d 条' % (ch, hit))
    open(fp, 'wb').write('\n'.join(lines).encode('utf-8'))
    vp = os.path.join(MASTER, ch, 'version.txt')
    vb = vp + '.bak_previewfix_20261206'
    if not os.path.isfile(vb): shutil.copy2(vp, vb)
    oldv = open(vp, encoding='utf-8-sig').read().strip()
    open(vp, 'wb').write((VER + '\n').encode('utf-8'))
    print('   %-13s version %s -> %s' % (ch, oldv, VER))

# 同步到 web 侧（web 的清单可能与 master 是同一文件或副本，逐通道核对）
print('== 5) 渠道目录核对 ==')
for ch in ('Launcher', 'Launcher_dev', 'Launcher_pub'):
    for base in (MASTER, os.path.join(WEB, ch), os.path.join(WEB, ch.lower())):
        fp = os.path.join(base, 'files.txt')
        if os.path.isfile(fp):
            txt = open(fp, 'rb').read().decode('utf-8')
            for ln in txt.split('\n'):
                if ln.startswith('package/470_SQ.pack|'):
                    print('   %-70s %s' % (fp, ln.split('|')[2][:12]))
print('DONE')
