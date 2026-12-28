import sqlite3, os, datetime, sys

base = r'D:\G22_E_CLOUD_BACKUP\G22-434-P1_20261227\syncdiskDatabase\36a8fe20a8c8699a5184188b5371eba0\3350448\1652224BA4AE981B0B87D7964A3C62B3'
def ro(p):
    return sqlite3.connect('file:///' + p.replace('\\','/') + '?mode=ro&immutable=1', uri=True)

def ts(v):
    if v is None: return ''
    try:
        v = int(v)
        if v > 10**12: v = v/1000
        if v > 10**11: return datetime.datetime.utcfromtimestamp(v).strftime('%Y-%m-%d %H:%M:%S')+'Z'
        return str(v)
    except Exception:
        return str(v)

c = ro(os.path.join(base,'syncdiskLocalEventDB_v1.db'))
cur = c.cursor()

def show(rows, title, limit=400):
    print('='*80); print(title, 'n=', len(rows))
    print('op|status|fileName|filePath|size|createTime|localModify|oldFilePath')
    for r in rows[:limit]:
        print('|'.join(str(x) if x is not None else '' for x in r))

# 1) 任何事件里出现 频道进度监视
q1 = """select operType,fileStatus,fileName,filePath,fileSize,createTime,localModifyTime,oldFilePath
from SyncdiskLocalEventTable where fileName like '%频道进度监视%' order by createTime"""
show(cur.execute(q1).fetchall(), 'EVENTS: 频道进度监视')

# 2) Production 根目录 bat 的事件（filePath 为 Production 直属）
q2 = """select operType,fileStatus,fileName,filePath,fileSize,createTime,localModifyTime,oldFilePath
from SyncdiskLocalEventTable
where fileName like '%.bat' and (filePath like '%01_Server\\Production' or filePath like '%01_Server/Production' or filePath like '%_newshop\\server%')
order by createTime"""
rows2 = cur.execute(q2).fetchall()
show(rows2, 'EVENTS: *.bat under 01_Server\\Production (any depth)')

# 3) 全部 operType 分布
print('='*80,'OPER TYPE DIST')
for r in cur.execute('select operType,count(*) from SyncdiskLocalEventTable group by operType order by 2 desc'):
    print(r)
# 4) fileStatus 分布
print('='*80,'FILE STATUS DIST')
for r in cur.execute('select fileStatus,count(*) from SyncdiskLocalEventTable group by fileStatus order by 2 desc limit 20'):
    print(r)
c.close()
