# -*- coding: utf-8 -*-
"""G22-448 只读查询：从天翼云盘索引库副本提取 9 个缺失 ZIP 的云端登记行。"""
import sqlite3, json, sys

DB = r"D:\G22_E_CLOUD_BACKUP\G22-434-P1_20261227\syncdiskDatabase\36a8fe20a8c8699a5184188b5371eba0\3350448\1652224BA4AE981B0B87D7964A3C62B3\syncComplete.db"
NAMES = [
    "publish.zip",
    "wwwroot.zip",
    "wwwroot1.zip",
    "sqlbak最后备份.zip",
    "sqlbak空数据库.zip",
    "Redis-x64-3.2.100.zip",
    "充值系统源码.zip",
    "排行榜服务器代码.zip",
    "新版登录器和源码 仿官方样式.zip",
]

con = sqlite3.connect("file:%s?mode=ro&immutable=1" % DB, uri=True)
con.row_factory = sqlite3.Row
cols = [r[1] for r in con.execute("PRAGMA table_info(syncCompleteTable)")]
print("COLUMNS:", cols)
out = {}
for n in NAMES:
    rows = con.execute(
        "SELECT path,sid,size,version,type,status,syncTime FROM syncCompleteTable WHERE path LIKE ?",
        ("%" + n,),
    ).fetchall()
    out[n] = [dict(r) for r in rows]
    print("\n==", n, "hits=", len(rows))
    for r in rows:
        print("   ", r["path"], "|", r["size"], "|", r["status"], "|", r["syncTime"], "| sid=", r["sid"])
con.close()
with open(sys.argv[1] if len(sys.argv) > 1 else "zips_cloud_rows.json", "w", encoding="utf-8") as f:
    json.dump(out, f, ensure_ascii=False, indent=2)
