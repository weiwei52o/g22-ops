import sqlite3, os, csv, datetime

base = r'D:\G22_E_CLOUD_BACKUP\G22-434-P1_20261227\syncdiskDatabase\36a8fe20a8c8699a5184188b5371eba0\3350448\1652224BA4AE981B0B87D7964A3C62B3'
prod = r'D:\G22_CENTER\01_Server\Production'
ev = r'D:\G22_CENTER\07_Deploy\G22-447\evidence'
def ro(p):
    return sqlite3.connect('file:///' + p.replace('\\','/') + '?mode=ro&immutable=1', uri=True)
def fmt(ms):
    if not ms: return ''
    return datetime.datetime.fromtimestamp(int(ms)/1000, datetime.timezone(datetime.timedelta(hours=8))).strftime('%Y-%m-%d %H:%M:%S')

c = ro(os.path.join(base,'syncComplete.db')); cur=c.cursor()
rows = cur.execute("""select path,size,syncTime from syncCompleteTable
where path like '/01_Server/Production/%'""").fetchall()
c.close()
bats = {}
for p,size,st in rows:
    n = p.rsplit('/',1)[1]
    if n.lower().endswith(('.bat','.cmd')):
        bats.setdefault(p, []).append((size, st))

out = os.path.join(ev,'E03_cloud_all_bats_recursive.csv')
with open(out,'w',newline='',encoding='utf-8') as f:
    w=csv.writer(f); w.writerow(['RelPath','CloudSizeLatest','ObsRows','LatestSyncTime','ExistsNow','NowBytes','SameSize'])
    miss=0; present=0; mism=0
    for p in sorted(bats, key=lambda s: s.lower()):
        lst=sorted(bats[p], key=lambda x: x[1] or 0); csize=lst[-1][0]
        lp = p.replace('/01_Server/Production/','').replace('/', '\\')
        real = os.path.join(prod, lp)
        ex = os.path.isfile(real)
        b = os.path.getsize(real) if ex else ''
        same = (b==csize) if ex else ''
        if ex: present+=1
        else: miss+=1
        if ex and not same: mism+=1
        w.writerow([lp, csize, len(lst), fmt(lst[-1][1]), ex, b, same])
print('cloud_bat_paths', len(bats), 'present', present, 'missing', miss, 'size_mismatch', mism)
for p in sorted(bats):
    lp = p.replace('/01_Server/Production/','')
    if not os.path.isfile(os.path.join(prod, lp.replace('/', '\\'))):
        print('MISSING_BAT:', lp, [s for s,_ in bats[p]])
