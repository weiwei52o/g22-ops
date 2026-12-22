import os, collections

p = r'D:\g22\_origshop\rar_list_gbk.txt'
raw = open(p,'rb').read()
try:
    s = raw.decode('gbk', 'replace')
except Exception:
    s = raw.decode('utf-8', 'replace')
if '\x00' in s[:200]:
    s = raw[2:].decode('utf-16-le','replace')

blocks = s.split('\r\n\r\n') if '\r\n\r\n' in s else s.split('\n\n')
print('块数:', len(blocks))

orig = {}
for blk in blocks:
    d = {}
    for line in blk.splitlines():
        if ' = ' in line:
            k,v = line.split(' = ',1)
            d[k.strip()] = v.strip()
    path = d.get('Path')
    if not path or d.get('Folder') == '+': continue
    path = path.replace('\\','/')
    if not path.startswith('server/GameServer64_ch1/'): continue
    rel = path[len('server/GameServer64_ch1/'):]
    try: sz = int(d.get('Size') or -1)
    except: sz = -1
    orig[rel] = (sz, d.get('CRC'))

print('原版 GameServer64_ch1 文件数:', len(orig))
if not orig:
    # 诊断
    for blk in blocks[:3]:
        print('---BLOCK---'); print(blk[:400])

base = r'D:\g22\_newshop\server\GameServer64_ch1'
missing, size_diff, same = [], [], 0
for rel,(sz,crc) in orig.items():
    fp = os.path.join(base, rel.replace('/', '\\'))
    if not os.path.exists(fp):
        missing.append((rel, sz)); continue
    cur = os.path.getsize(fp)
    if cur != sz: size_diff.append((rel, sz, cur))
    else: same += 1

print('缺失:', len(missing), ' 大小不同:', len(size_diff), ' 大小相同:', same)
print('\n=== 缺失（按前3层目录汇总）===')
cnt = collections.Counter('/'.join(r.split('/')[:3]) for r,_ in missing)
for k,v in cnt.most_common(25): print(f'  {v:>5}  {k}')
print('\n=== 缺失明细（前 60）===')
for r,sz in missing[:60]: print(f'  {sz:>10}  {r}')
