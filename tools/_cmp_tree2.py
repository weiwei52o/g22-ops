import os, collections

p = r'D:\g22\_origshop\rar_list_gbk.txt'
raw = open(p,'rb').read()
s = raw.decode('gbk', 'replace')
blocks = s.split('\r\n\r\n') if '\r\n\r\n' in s else s.split('\n\n')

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

def skip(rel):
    r = rel.lower()
    if r.startswith('cache/'): return True
    if r.startswith('log/'): return True
    if r.endswith('.log') or r.endswith('.mdmp') or r.endswith('.etl'): return True
    return False

base = r'D:\g22\_newshop\server\GameServer64_ch1'
missing, size_diff = [], []
for rel,(sz,crc) in orig.items():
    if skip(rel): continue
    fp = os.path.join(base, rel.replace('/','\\'))
    if not os.path.exists(fp):
        missing.append((rel, sz)); continue
    cur = os.path.getsize(fp)
    if cur != sz: size_diff.append((rel, sz, cur))

print('过滤后原版有效文件:', sum(1 for r in orig if not skip(r)))
print('缺失:', len(missing), '大小不同:', len(size_diff))
print('\n=== 缺失（按前2层目录汇总）===')
cnt = collections.Counter('/'.join(r.split('/')[:2]) for r,_ in missing)
for k,v in cnt.most_common(30): print(f'  {v:>5}  {k}')
print('\n=== 缺失明细（非 data 目录优先，前 40）===')
nd = [(r,s) for r,s in missing if not r.startswith('data/')]
for r,sz in nd[:40]: print(f'  {sz:>10}  {r}')
print('\n=== data 下缺失明细（前 50）===')
dd = [(r,s) for r,s in missing if r.startswith('data/')]
for r,sz in dd[:50]: print(f'  {sz:>10}  {r}')
print('\n=== 大小不同（前 30）===')
for r,o,c in size_diff[:30]: print(f'  原{o:>10} 现{c:>10}  {r}')
