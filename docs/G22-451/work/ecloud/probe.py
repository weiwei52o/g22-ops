import sqlite3, sys, os
p = r"D:\G22_CENTER\07_Deploy\G22-451\work\ecloud\syncdiskRepoDB.db"
con = sqlite3.connect("file:%s?mode=ro" % p.replace("\\","/"), uri=True)
cur = con.cursor()
tabs = [r[0] for r in cur.execute("select name from sqlite_master where type='table'")]
print("TABLES:", tabs)
for t in tabs:
    try:
        cols = [c[1] for c in cur.execute("PRAGMA table_info(%s)" % t)]
        n = cur.execute("select count(*) from %s" % t).fetchone()[0]
        print("--", t, "rows=", n, "cols=", cols)
    except Exception as e:
        print("--", t, "ERR", e)
con.close()
