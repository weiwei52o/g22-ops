import sqlite3, os, datetime

base = r'D:\G22_E_CLOUD_BACKUP\G22-434-P1_20261227\syncdiskDatabase\36a8fe20a8c8699a5184188b5371eba0\3350448\1652224BA4AE981B0B87D7964A3C62B3'
def ro(p):
    return sqlite3.connect('file:///' + p.replace('\\','/') + '?mode=ro&immutable=1', uri=True)

def us(v):
    if v in (None,'',0): return ''
    try:
        v=int(v)
        return datetime.datetime.utcfromtimestamp(v/1e6).strftime('%Y-%m-%d %H:%M:%S')
    except Exception:
        return str(v)

# A) 非 1 类操作
c = ro(os.path.join(base,'syncdiskLocalEventDB_v1.db')); cur=c.cursor()
print('='*80,'NON-OP1 EVENTS')
for r in cur.execute("""select operType,fileStatus,fileName,filePath,fileSize,createTime,localModifyTime,oldFilePath,oldFileName,createTime
from SyncdiskLocalEventTable where operType<>1 order by createTime"""):
    print('|'.join(str(x) if x is not None else '' for x in r))
print('OP7 detail:')
for r in cur.execute("""select operType,fileName,filePath,oldFilePath,oldFileName,createTime,extendJson
from SyncdiskLocalEventTable where operType=7"""):
    print('|'.join(str(x)[:300] if x is not None else '' for x in r))
c.close()

# B) 云端索引：Production 一层条目
c = ro(os.path.join(base,'syncComplete.db')); cur=c.cursor()
print('='*80,'SYNCCOMPLETE: /01_Server/Production direct children')
rows = cur.execute("""select path,size,type,status,syncTime from syncCompleteTable
where path like '/01_Server/Production/%'""").fetchall()
kids = [r for r in rows if '/' not in r[0][len('/01_Server/Production/'):]]
print('rows_total', len(rows), 'direct', len(kids))
kids.sort(key=lambda r: r[0])
for r in kids:
    print('|'.join(str(x) if x is not None else '' for x in r))
c.close()
