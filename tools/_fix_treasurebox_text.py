# -*- coding: utf-8 -*-
"""把 92394/92395/92396 三个宝箱的韩文名/说明改成中文（键 48785/48786/48791-48794）。"""
import os, shutil, hashlib

UPD = r'D:\g22\_newshop\server\_master\updates\data\local\xml\ItemDB.china.txt'

NEW = {
    '48785': '卡拉杰克的宝物箱',
    '48786': '装有昔日船长卡拉杰克探险所得之物的宝箱。据说里面有可向博伊特换取探险经验的遗物，以及艾琳生活的实用道具。',
    '48791': '火焰之翼扭蛋券',
    '48792': '翠光热时间水晶球',
    '48793': '蕴含各种色彩羽翼的玲珑水晶。怀着恳切的心意凝视，便能获得神秘奖励。',
    '48794': '散发翠绿光芒的热时间水晶球。打开似乎能得到漂亮的服饰。',
}

bak = UPD + '.bak_20261214_宝箱汉化'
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