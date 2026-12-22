import re, os
LIST=r'D:\g22\_tools\_orig_rar_list.txt'
LIVE=r'D:\g22\server_yd\server\GameServer64_ch1'
pat=re.compile(r'^(\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}) (\S{5})\s+(\d+)\s+(\d+)\s+(.+?)\s*$')
pkg={}
for line in open(LIST,encoding='utf-8',errors='replace'):
    m=pat.match(line.rstrip('\n'))
    if not m: continue
    date,attr,size,comp,p=m.groups()
    if 'D' in attr: continue
    p=p.replace('/','\\'); low=p.lower()
    if not low.startswith('server\\gameserver64_ch1\\data\\'): continue
    rel=p[len('server\\GameServer64_ch1\\'):]
    if '\ufffd' in rel or '?' in rel: continue
    pkg[rel.lower()]=(rel,int(size),date)
live={}
for root,dirs,files in os.walk(LIVE):
    for fn in files:
        full=os.path.join(root,fn); rel=os.path.relpath(full,LIVE)
        if not rel.lower().startswith('data\\'): continue
        st=os.stat(full); live[rel.lower()]=(rel,st.st_size,st.st_mtime)
missing=[(r,s,d) for k,(r,s,d) in pkg.items() if k not in live]
print('pkg real files:',len(pkg),' missing:',len(missing))
for r,s,d in sorted(missing)[:30]: print('  MISSING',r,s,d)
