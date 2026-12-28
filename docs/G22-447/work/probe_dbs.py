import sqlite3, os, sys, json

base = r'D:\G22_E_CLOUD_BACKUP\G22-434-P1_20261227\syncdiskDatabase\36a8fe20a8c8699a5184188b5371eba0\3350448\1652224BA4AE981B0B87D7964A3C62B3'

def ro(path):
    uri = 'file:///' + path.replace('\\','/') + '?mode=ro&immutable=1'
    return sqlite3.connect(uri, uri=True)

for name in ['syncComplete.db','syncdiskLocalEventDB_v1.db']:
    p = os.path.join(base, name)
    print('='*70)
    print('DB', name, os.path.getsize(p))
    try:
        c = ro(p)
        cur = c.cursor()
        tabs = [r[0] for r in cur.execute("select name from sqlite_master where type='table'")]
        print('TABLES', tabs)
        for t in tabs:
            cols = [r[1] for r in cur.execute(f'pragma table_info("{t}")')]
            try:
                n = cur.execute(f'select count(*) from "{t}"').fetchone()[0]
            except Exception as e:
                n = 'ERR:'+str(e)[:40]
            print(f'  {t}  rows={n}  cols={cols}')
        c.close()
    except Exception as e:
        print('OPEN_FAIL', type(e).__name__, e)
