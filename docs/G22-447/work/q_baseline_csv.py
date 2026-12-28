import sqlite3, os, datetime, csv, json

base = r'D:\G22_E_CLOUD_BACKUP\G22-434-P1_20261227\syncdiskDatabase\36a8fe20a8c8699a5184188b5371eba0\3350448\1652224BA4AE981B0B87D7964A3C62B3'
out = r'D:\G22_CENTER\07_Deploy\G22-447\evidence\E01_cloud_baseline_Production_root.csv'
def ro(p):
    return sqlite3.connect('file:///' + p.replace('\\','/') + '?mode=ro&immutable=1', uri=True)

c = ro(os.path.join(base,'syncComplete.db')); cur=c.cursor()
rows = cur.execute("""select path,size,type,status,syncTime,version from syncCompleteTable
where path like '/01_Server/Production/%'""").fetchall()
kids = [r for r in rows if '/' not in r[0][len('/01_Server/Production/'):]]
print('direct_raw_rows', len(kids))
print('status dist', sorted({r[3] for r in kids}))
print('type dist', sorted({r[2] for r in kids}))
# 去重：同名取最新 syncTime
best = {}
for p,size,typ,status,st,ver in kids:
    name = p.rsplit('/',1)[1]
    if name not in best or (st or 0) > (best[name][4] or 0):
        best[name] = (p,size,typ,status,st,ver)
print('distinct_names', len(best))
def fmt(us):
    if not us: return ''
    return datetime.datetime.utcfromtimestamp(int(us)/1e6).strftime('%Y-%m-%d %H:%M:%S')
with open(out,'w',newline='',encoding='utf-8') as f:
    w=csv.writer(f)
    w.writerow(['Name','CloudSize','Type','Status','SyncTimeUTC','Versions','ObservedRows'])
    for name in sorted(best, key=lambda s: (s.lower())):
        p,size,typ,status,st,ver = best[name]
        versions = len({(r[1],r[4]) for r in kids if r[0].rsplit('/',1)[1]==name})
        w.writerow([name,size,typ,status,fmt(st),versions,sum(1 for r in kids if r[0].rsplit('/',1)[1]==name)])
print('written', out)
c.close()
