import sqlite3, json
p = r"D:\G22_CENTER\07_Deploy\G22-451\work\ecloud\syncdiskRepoDB.db"
con = sqlite3.connect("file:%s?mode=ro" % p.replace("\\","/"), uri=True)
cur = con.cursor()
cur.row_factory = sqlite3.Row
for r in cur.execute("select * from SyncdiskRepoInfoTable"):
    d = dict(r); d.pop('localPathMD5', None)
    print(json.dumps(d, ensure_ascii=False, indent=1))
con.close()
