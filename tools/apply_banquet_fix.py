# -*- coding: utf-8 -*-
import os, re, shutil, hashlib

BK = r'D:\G22_PROJECT_MEMORY\_backups\20261129_banquet'
os.makedirs(BK, exist_ok=True)

CH1 = r'D:\g22\_newshop\server\GameServer64_ch1\data'
HOUSE = r'D:\g22\_newshop\server\GameServer64_house\data'

files = [
    ('Banquet.xml', os.path.join(CH1, 'db', 'Banquet.xml')),
    ('Banquet_house.xml', os.path.join(HOUSE, 'db', 'Banquet.xml')),
    ('BasicEventList.china.txt', os.path.join(CH1, 'local', 'xml', 'BasicEventList.china.txt')),
    ('BasicEventList_house.china.txt', os.path.join(HOUSE, 'local', 'xml', 'BasicEventList.china.txt')),
]

print('=== 备份 ===')
for tag, p in files:
    dst = os.path.join(BK, tag)
    shutil.copy2(p, dst)
    h = hashlib.sha256(open(dst, 'rb').read()).hexdigest()[:16]
    print('  %-38s -> %s  %d B  SHA %s' % (p.replace(CH1, '..').replace(HOUSE, '..h'), dst, os.path.getsize(dst), h))

print('\n=== 改 ch1 Banquet.xml ===')
pb = os.path.join(CH1, 'db', 'Banquet.xml')
raw = open(pb, 'rb').read()
t = raw.decode('utf-16')
print('  原 %d B  SHA %s' % (len(raw), hashlib.sha256(raw).hexdigest()[:16]))

m22 = re.search(r'<Info\s+begin_time="190000"[^>]*?/>', t)
assert m22, '未找到第22行'
old22 = m22.group(0)
new22 = '<Info  begin_time="190000" running_time="7200" begin_prepare_time="1800" finish_prepare_time="300" day_of_week="6|0" exp_value="1500" exp_interval="60" />'
t = t.replace(old22, new22, 1)
print('  22旧: %s' % old22.strip())
print('  22新: %s' % new22)

def annotate(pat):
    global t
    m = re.search(pat, t)
    if not m:
        return 'NOTFOUND'
    s = m.group(0)
    if '<!--' in t[max(0, m.start() - 12):m.start()]:
        return 'ALREADY'
    t = t.replace(s, '<!-- ' + s.strip() + ' -->', 1)
    return 'OK'

r23 = annotate(r'<Info\s+feature="gfG16BanquetRenewal"\s+begin_time="000000"[^>]*?/>')
r24 = annotate(r'<Info\s+feature="gfG16BanquetRenewal"\s+local="usa"[^>]*?/>')
print('  23行注释: %s' % r23)
print('  24行注释: %s' % r24)

open(pb, 'wb').write(t.encode('utf-16'))
nb = open(pb, 'rb').read()
print('  新 %d B  SHA %s' % (len(nb), hashlib.sha256(nb).hexdigest()[:16]))

import xml.etree.ElementTree as ET
body = t.split('?>', 1)[1] if '?>' in t else t
ET.fromstring(body)
print('  XML 解析: OK')

print('\n=== 同步 house Banquet.xml ===')
shutil.copy2(pb, os.path.join(HOUSE, 'db', 'Banquet.xml'))
print('  house SHA %s' % hashlib.sha256(open(os.path.join(HOUSE, 'db', 'Banquet.xml'), 'rb').read()).hexdigest()[:16])

print('\n=== 改 BasicEventList.china.txt ===')
pc = os.path.join(CH1, 'local', 'xml', 'BasicEventList.china.txt')
raw = open(pc, 'rb').read()
print('  原 %d B  头三字节 %s' % (len(raw), raw[:3]))

if raw[:2] == b'\xff\xfe':
    enc_used = 'utf-16'
elif raw[:3] == b'\xef\xbb\xbf':
    enc_used = 'utf-8-sig'
else:
    enc_used = 'utf-8'
print('  判定编码: %s' % enc_used)
tc = raw.decode(enc_used)
print('  前两行: %r' % tc.splitlines()[:2])

repls = {
    '485\t爱琳一周王城宴会活动开始了。': '485\t王城宴会今夜开启，诚邀各位前往敦巴伦赴宴。',
    '487\t爱琳一周王城宴会活动正在火热进行中。': '487\t王城宴会正在敦巴伦举行。',
    '489\t爱琳一周王城宴会活动结束了。': '489\t王城宴会落幕，感谢各位光临。',
}
ok = 0
for k, v in repls.items():
    if k in tc:
        tc = tc.replace(k, v, 1)
        ok += 1
        print('  命中: %s' % k[:36])
    else:
        print('  未命中: %s' % k[:36])
print('  命中数 %d/3' % ok)

open(pc, 'wb').write(tc.encode(enc_used))
print('  新 %d B  SHA %s' % (os.path.getsize(pc), hashlib.sha256(open(pc, 'rb').read()).hexdigest()[:16]))

shutil.copy2(pc, os.path.join(HOUSE, 'local', 'xml', 'BasicEventList.china.txt'))
print('  house 文本 SHA %s' % hashlib.sha256(open(os.path.join(HOUSE, 'local', 'xml', 'BasicEventList.china.txt'), 'rb').read()).hexdigest()[:16])

print('\n=== 回读 Banquet.xml 的 Info 段 ===')
tb = open(pb, 'rb').read().decode('utf-16')
for ln in tb.splitlines():
    if '<Info' in ln or 'InfoList' in ln:
        print('  ', ln.strip()[:300])

print('\n=== 回读文本表 485/487/489 ===')
tc2 = open(pc, 'rb').read().decode(enc_used)
for ln in tc2.splitlines():
    if ln.startswith(('485\t', '487\t', '489\t')):
        print('  ', ln[:200])
