import re,os,collections
def dec(p):
    b=open(p,'rb').read()
    if b[:2]==b'\xff\xfe': return b.decode('utf-16',errors='ignore')
    if b[:3]==b'\xef\xbb\xbf': return b[3:].decode('utf-8',errors='ignore')
    try: return b.decode('utf-8')
    except: return b.decode('utf-16',errors='ignore')
ruin=r'D:\g22\_newshop\server\GameServer64_ch1\data\db\Ruin'
rp=dec(os.path.join(ruin,'RelicPositions.xml'))
groups=[]
for m in re.finditer(r'<relic_position\s+file="([^"]+)"\s*>(.*?)</relic_position>',rp,flags=re.S):
    f=m.group(1); body=m.group(2)
    ids=[int(x) for x in re.findall(r'<relic\s+id="(\d+)"',body)]
    groups.append((f,ids))
mismatch=[]
for f,ids in groups:
    p=os.path.join(ruin,f)
    n=None; idxmax=None; idxset=set()
    if os.path.exists(p):
        t=dec(p)
        pos=re.findall(r'<position\s+([^>]*)/>',t)
        idxs=[int(re.search(r'index="(\d+)"',a).group(1)) for a in pos if re.search(r'index="(\d+)"',a)]
        idxset=set(idxs)
        n=len(pos); idxmax=max(idxs) if idxs else 0
    if n is not None and n!=len(ids):
        mismatch.append((f,len(ids),n,idxmax,sorted(idxset)==list(range(1,n+1))))
print('组数',len(groups),'数量不一致的组:',len(mismatch))
for x in mismatch: print('  ',x)
print('\nanthell_1 检查:')
for f,ids in groups:
    if f=='anthell_1.xml':
        t=dec(os.path.join(ruin,f))
        pos=re.findall(r'<position[^>]*index="(\d+)"[^>]*/>',t)
        print('  relic ids',len(ids),'位置数',len(pos),'位置 index',pos[:3],'...',pos[-3:])
        print('  ids 连续?',ids==list(range(min(ids),min(ids)+len(ids))))
print('\nRelicInfo 2001 原文块:')
ri=dec(os.path.join(ruin,'RelicInfo.xml'))
m=re.search(r'[ \t]*<relic\s+id="2001".*?</relic>',ri,flags=re.S)
print(repr(m.group(0)))
print('\nRelicInfo 文件头/缩进风格:')
print(repr(ri[:120]))