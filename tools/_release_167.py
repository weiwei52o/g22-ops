# -*- coding: utf-8 -*-
"""1.5.67 发版：试穿三框改绑官方控件（删装饰副本 + 放开 newcharacter2renewal 的 PreviewTitle/PreviewFrame）"""
import os, shutil, hashlib, time, subprocess

SRC = r'D:\MabinogiPotato\package\470_SQ.pack'
MASTER = r'D:\g22\_newshop\server\_master'
WEB = r'D:\g22\_newshop\server\wwwroot\web'
M_PKG = os.path.join(MASTER, 'updates', 'package')
W_PKG = os.path.join(WEB, 'updates', 'package')
VER = '1.5.67'
SIGN = r'D:\g22\_tools\launcher_signing\签名更新清单.ps1'


def sha256(p):
    h = hashlib.sha256()
    with open(p, 'rb') as f:
        for b in iter(lambda: f.read(1 << 22), b''):
            h.update(b)
    return h.hexdigest()


size = os.path.getsize(SRC); sh = sha256(SRC)
print('pack size=%d sha=%s' % (size, sh))

# chunks
out = os.path.join(M_PKG, '470_SQ.pack.chunks')
BS = 1048576; t0 = time.time(); off = 0; n = 0; changed = []
old = {}
if os.path.exists(out):
    for ln in open(out, encoding='utf-8'):
        o, l, h = ln.split(); old[int(o)] = h.strip()
with open(SRC, 'rb') as f, open(out + '.tmp', 'w', encoding='utf-8', newline='\n') as w:
    while True:
        b = f.read(BS)
        if not b: break
        h = hashlib.md5(b).hexdigest()
        if old.get(off) != h: changed.append(off)
        w.write('%d %d %s\n' % (off, len(b), h))
        off += len(b); n += 1
os.replace(out + '.tmp', out)
print('chunks blocks=%d 变化块数=%d 偏移=%s %.1fs' % (n, len(changed), changed[:6], time.time() - t0))

# 推送
def push(src, dst):
    tmp = dst + '.new'
    shutil.copy2(src, tmp)
    try:
        os.replace(tmp, dst)
    except PermissionError:
        time.sleep(1.2)
        os.replace(tmp, dst)
    print('  ->', dst, os.path.getsize(dst))

push(SRC, os.path.join(M_PKG, '470_SQ.pack'))
push(SRC, os.path.join(W_PKG, '470_SQ.pack'))
push(out, os.path.join(W_PKG, '470_SQ.pack.chunks'))

# 清单
for ch in ('Launcher', 'Launcher_dev', 'Launcher_pub'):
    fp = os.path.join(MASTER, ch, 'files.txt')
    if not os.path.isfile(fp): continue
    bak = fp + '.bak_167'
    if not os.path.isfile(bak): shutil.copy2(fp, bak)
    lines = open(fp, 'rb').read().decode('utf-8').split('\n')
    hit = 0
    for i, ln in enumerate(lines):
        if ln.startswith('package/470_SQ.pack|'):
            p = ln.split('|'); p[1] = str(size); p[2] = sh
            lines[i] = '|'.join(p); hit += 1
    assert hit == 1, (ch, hit)
    open(fp, 'wb').write('\n'.join(lines).encode('utf-8'))
    vp = os.path.join(MASTER, ch, 'version.txt')
    vb = vp + '.bak_167'
    if not os.path.isfile(vb): shutil.copy2(vp, vb)
    open(vp, 'wb').write((VER + '\n').encode('utf-8'))
    r = subprocess.run(['pwsh', '-NoProfile', '-File', SIGN, '-Manifest', fp, '-Version', VER, '-Write'],
                       capture_output=True, text=True)
    print('%-13s 清单已改 rc=%d sig=%s' % (ch, r.returncode,
          'OK' if 'launcher-pubkey : True' in (r.stdout or '') else (r.stdout or '')[-200:]))
print('DONE  sha=%s' % sh)
