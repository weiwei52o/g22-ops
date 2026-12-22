import sys, zlib, json, os, io
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp

SRC_DATA = r'D:\MabinogiPotato\data\local\xml\Race.china.txt'
NAMES = json.load(open(r'D:\g22\_tools\_petid_names.json', encoding='utf-8'))['map']

raw = open(SRC_DATA, 'rb').read()
assert raw[:2] == b'\xff\xfe', 'data 文件不是 UTF-16LE BOM'
text = raw[2:].decode('utf-16-le')
lines = [ln for ln in text.replace('\r\n', '\n').split('\n')]
keep = [ln for ln in lines if ln.strip()]
keys = [int(ln.split('\t')[0]) for ln in keep if ln.split('\t')[0].strip().isdigit()]
print('原键数', len(keys))
assert len(set(keys)) == len(keys)

add = sorted(((int(p), n) for p, n in NAMES.items()))
existing = set(str(k) for k in keys)
dupe = [p for p, _ in add if str(p) in existing]
print('与现有键冲突', dupe)
new_lines = keep + ['%d\t%s' % (p, n) for p, n in add]
print('新键数', len(new_lines))

# 排序校验（原文件不严格升序，只保证新增块升序）
print('新增块升序', [p for p, _ in add] == sorted(p for p, _ in add))

body = '\r\n'.join(new_lines) + '\r\n'
open(r'D:\g22\_tools\_race_china_new_utf8.txt', 'wb').write(b'\xef\xbb\xbf' + body.encode('utf-8'))
open(r'D:\g22\_tools\_race_china_new_u16.txt', 'wb').write(b'\xff\xfe' + body.encode('utf-16-le'))
print('UTF8', os.path.getsize(r'D:\g22\_tools\_race_china_new_utf8.txt'), 'UTF16', os.path.getsize(r'D:\g22\_tools\_race_china_new_u16.txt'))

# 回读校验
for path, enc in [(r'D:\g22\_tools\_race_china_new_utf8.txt', 'utf-8-sig'), (r'D:\g22\_tools\_race_china_new_u16.txt', 'utf-16')]:
    t = open(path, 'rb').read().decode(enc)
    m = {}
    for ln in t.replace('\r\n', '\n').split('\n'):
        if '\t' in ln:
            k, v = ln.split('\t', 1)
            if k.strip().isdigit(): m[k.strip()] = v
    miss = [p for p in NAMES if p not in m]
    bad = [p for p in NAMES if m.get(p, '') != NAMES[p]]
    print(os.path.basename(path), '键数', len(m), '缺', len(miss), '值错', len(bad))
