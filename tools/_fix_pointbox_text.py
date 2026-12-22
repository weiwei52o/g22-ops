# -*- coding: utf-8 -*-
"""脚本已全部还原官方：把 1000点券箱 / 1万点券箱 的文案改回与官方脚本一致的数值。"""
import os, shutil, hashlib

UPD = r'D:\g22\_newshop\server\_master\updates\data\local\xml\ItemDB.china.txt'

NEW = {
    'sq02433': '1000点券礼箱',
    'sq02434': '每使用1个可获得1000点点数（点券），不计入赞助活动和累计赞助。',
    'sq01455': '1万点券礼箱',
    'sq01456': '每使用1个可获得1万点点数（点券），不计入赞助活动和累计赞助。',
}

bak = UPD + '.bak_20261214_点券还原'
if not os.path.exists(bak):
    shutil.copy2(UPD, bak)
    print('备份 ->', bak)

raw = open(UPD, 'rb').read()
had_bom = raw[:3] == b'\xef\xbb\xbf'
lines = raw.decode('utf-8-sig').split('\n')
hit = {}
for i, line in enumerate(lines):
    body = line.rstrip('\r')
    k, sep, _ = body.partition('\t')
    if sep and k in NEW:
        cr = '\r' if line.endswith('\r') else ''
        lines[i] = k + '\t' + NEW[k] + cr
        hit[k] = True
print('命中:', sorted(hit))
miss = [k for k in NEW if k not in hit]
if miss:
    raise SystemExit('缺键: %s' % miss)

out = '\n'.join(lines).encode('utf-8')
if had_bom:
    out = b'\xef\xbb\xbf' + out
open(UPD, 'wb').write(out)
print('新大小', len(out), 'sha256', hashlib.sha256(out).hexdigest())