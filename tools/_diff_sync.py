import re
log = open(r'D:\g22\_audit\launcher_YOUYOU_20261203_205122.log', encoding='utf-8', errors='ignore').read()
synced = set(re.findall(r'sync: (\S+) local=', log))
man = []
for ln in open(r'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt', encoding='utf-8', errors='ignore'):
    ln = ln.strip()
    if not ln or ln.startswith('#'): continue
    man.append(ln.split('|')[0])
print('清单条目', len(man), '日志同步条目', len(synced))
missing = [p for p in man if p.replace('/', '\\') not in synced and p not in synced]
print('清单里没出现在日志里的:', len(missing))
for p in missing: print('   ', p)
