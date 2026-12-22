import io, collections
p = r'D:\g22\_origshop\rar_list.txt'
b = open(p,'rb').read()
s = b[2:].decode('utf-16-le','replace') if b[:2]==b'\xff\xfe' else b.decode('utf-8','replace')
blocks = s.split('\r\n\r\n') if '\r\n\r\n' in s else s.split('\n\n')
print('块数:', len(blocks))

top = collections.Counter()
files = 0
sample = []
for blk in blocks:
    d = {}
    for line in blk.splitlines():
        if ' = ' in line:
            k,v = line.split(' = ',1)
            d[k.strip()] = v.strip()
    path = d.get('Path')
    if not path: continue
    if d.get('Folder') == '+':
        continue
    files += 1
    parts = path.split('\\')
    top['\\'.join(parts[:3])] += 1
    if len(sample) < 5: sample.append((path, d.get('Size'), d.get('CRC')))

print('文件条目:', files)
print('\n=== 前 30 个顶级路径 ===')
for k,v in top.most_common(30):
    print(f'  {v:>7}  {k}')
print('\n=== 样本 ===')
for x in sample: print(' ', x)
