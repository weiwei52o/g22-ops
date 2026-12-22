import re
t=open(r'D:\g22\_tmp_wording\urls_pack.xml','rb').read().decode('utf-16')
print('chars', len(t))
for k in ['DungeonRanking','Ranking','HomePage','Shop','Website']:
    vals=re.findall(k+r'\s*=\s*"([^"]*)"', t)
    print(k, 'count', len(vals), vals[:3])
print('--- 含 dungeonboard / rd.343499 的行 ---')
for ln in t.split('\n'):
    if 'dungeonboard' in ln or '343499' in ln:
        print(repr(ln.strip()[:220]))