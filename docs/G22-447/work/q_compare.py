import sqlite3, os, datetime, csv, hashlib

base = r'D:\G22_E_CLOUD_BACKUP\G22-434-P1_20261227\syncdiskDatabase\36a8fe20a8c8699a5184188b5371eba0\3350448\1652224BA4AE981B0B87D7964A3C62B3'
prod = r'D:\G22_CENTER\01_Server\Production'
ev = r'D:\G22_CENTER\07_Deploy\G22-447\evidence'
def ro(p):
    return sqlite3.connect('file:///' + p.replace('\\','/') + '?mode=ro&immutable=1', uri=True)

def fmt(ms):
    if not ms: return ''
    return datetime.datetime.fromtimestamp(int(ms)/1000, datetime.timezone(datetime.timedelta(hours=8))).strftime('%Y-%m-%d %H:%M:%S')

def sha(p):
    h=hashlib.sha256()
    with open(p,'rb') as f:
        for chunk in iter(lambda: f.read(1<<20), b''):
            h.update(chunk)
    return h.hexdigest().upper()

c = ro(os.path.join(base,'syncComplete.db')); cur=c.cursor()
rows = cur.execute("""select path,size,type,status,syncTime from syncCompleteTable
where path like '/01_Server/Production/%'""").fetchall()
kids = [r for r in rows if '/' not in r[0][len('/01_Server/Production/'):]]
obs = {}
for p,size,typ,status,st in kids:
    name = p.rsplit('/',1)[1]
    obs.setdefault(name, []).append((size, st))
c.close()

names = sorted(obs, key=lambda s: s.lower())
with open(os.path.join(ev,'E01_cloud_baseline_Production_root.csv'),'w',newline='',encoding='utf-8') as f:
    w=csv.writer(f); w.writerow(['Name','CloudSizeLatest','ObsRows','SyncTimes','Sizes'])
    for n in names:
        lst = sorted(obs[n], key=lambda x: x[1] or 0)
        w.writerow([n, lst[-1][0], len(lst),
                    ';'.join(fmt(s) for _,s in lst),
                    ';'.join(str(s) for s,_ in lst)])

# live comparison
with open(os.path.join(ev,'E02_live_vs_cloud_47.csv'),'w',newline='',encoding='utf-8') as f:
    w=csv.writer(f); w.writerow(['Name','CloudSizeLatest','ExistsNow','NowBytes','NowSha256','SizeMatch','IsBat'])
    missing=[]; mismatched=[]; present=0
    for n in names:
        p = os.path.join(prod, n)
        lst = sorted(obs[n], key=lambda x: x[1] or 0)
        csize = lst[-1][0]
        if os.path.isfile(p):
            b=os.path.getsize(p); s=sha(p); present+=1
            m = (b==csize)
            if not m: mismatched.append((n,csize,b))
            w.writerow([n,csize,'True',b,s,m,'True' if n.lower().endswith(('.bat','.cmd')) else 'False'])
        else:
            missing.append((n,csize))
            w.writerow([n,csize,'False','','','','True' if n.lower().endswith(('.bat','.cmd')) else 'False'])
print('distinct', len(names), 'present', present, 'missing', len(missing), 'size_mismatch', len(mismatched))
print('MISSING:')
for n,s in missing: print('  ', n, s)
print('SIZE_MISMATCH:')
for n,c,b in mismatched: print('  ', n, 'cloud', c, 'now', b)
