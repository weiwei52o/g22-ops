# -*- coding: utf-8 -*-
import subprocess, sys

SQLCMD = r'C:\Program Files\Microsoft SQL Server\Client SDK\ODBC\180\Tools\Binn\SQLCMD.EXE'

def sql(q):
    p = subprocess.run([SQLCMD, '-S', r'.\SQLEXPRESS', '-E', '-C', '-h', '-1', '-W', '-s', '\x01', '-d', 'mabinogi', '-Q', 'SET NOCOUNT ON;' + q],
                       capture_output=True)
    return p.stdout.decode('utf-8', 'replace')

cols = [l.split('\x01')[0].strip() for l in sql("SELECT name FROM sys.columns WHERE object_id=OBJECT_ID('dbo.pet') ORDER BY column_id").splitlines() if l.strip()]
print('列数:', len(cols))

def row(pid):
    parts = []
    for c in cols:
        parts.append("SELECT '%s' AS k, ISNULL(CONVERT(nvarchar(max), [%s]), '<NULL>') AS v FROM dbo.pet WHERE id=%d" % (c, c, pid))
    q = ' UNION ALL '.join(parts)
    out = sql(q)
    d = {}
    for line in out.splitlines():
        if '\x01' in line:
            k, v = line.split('\x01', 1)
            d[k.strip()] = v.strip()
    return d

a_id = int(sys.argv[1]); b_id = int(sys.argv[2])
A = row(a_id); B = row(b_id)
print('A 字段数 %d, B 字段数 %d' % (len(A), len(B)))
print('---- 差异字段 ----')
n = 0
for c in cols:
    va, vb = A.get(c, '?'), B.get(c, '?')
    if va != vb:
        n += 1
        sa, sb = va[:120], vb[:120]
        print('[%s] A=%s | B=%s' % (c, sa, sb))
print('差异字段数:', n)
