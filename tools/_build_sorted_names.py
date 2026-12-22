import os, json
SRC = r'D:\MabinogiPotato\data\local\xml\Race.china.txt'
raw = open(SRC, 'rb').read()
assert raw[:2] == b'\xff\xfe'
text = raw[2:].decode('utf-16-le')
rows = []
for ln in text.replace('\r\n', '\n').split('\n'):
    if '\t' not in ln: continue
    k, v = ln.split('\t', 1)
    k = k.strip()
    if not k.isdigit(): continue
    rows.append((int(k), v))
print('行数', len(rows), '唯一键', len(set(k for k, _ in rows)))
# 重复键：保留后出现的（新加的宠物键优先）
d = {}
for k, v in rows:
    d[k] = v
ks = sorted(d)
print('排序后键数', len(ks), '最小/最大', ks[0], ks[-1])
body = '\r\n'.join('%d\t%s' % (k, d[k]) for k in ks) + '\r\n'
open(r'D:\g22\_tools\_race_china_sorted_utf8.txt', 'wb').write(b'\xef\xbb\xbf' + body.encode('utf-8'))
open(r'D:\g22\_tools\_race_china_sorted_u16.txt', 'wb').write(b'\xff\xfe' + body.encode('utf-16-le'))
print('UTF8', os.path.getsize(r'D:\g22\_tools\_race_china_sorted_utf8.txt'), 'UTF16', os.path.getsize(r'D:\g22\_tools\_race_china_sorted_u16.txt'))
# 回读校验
for p, enc in [(r'D:\g22\_tools\_race_china_sorted_utf8.txt', 'utf-8-sig'), (r'D:\g22\_tools\_race_china_sorted_u16.txt', 'utf-16')]:
    t = open(p, 'rb').read().decode(enc)
    kk = [int(l.split('\t')[0]) for l in t.split('\r\n') if '\t' in l]
    print(os.path.basename(p), '键数', len(kk), '严格升序', kk == sorted(kk) and len(set(kk)) == len(kk))
names = json.load(open(r'D:\g22\_tools\_petid_names.json', encoding='utf-8'))['map']
print('宠物键齐全', sum(1 for p in names if int(p) in d), '/', len(names))
for k in ('2695', '200001', '5570'):
    print(k, d.get(int(k)))
