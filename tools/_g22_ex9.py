import re,os,collections
def dec(p):
    b=open(p,'rb').read()
    if b[:2]==b'\xff\xfe': return b.decode('utf-16',errors='ignore')
    if b[:3]==b'\xef\xbb\xbf': return b[3:].decode('utf-8',errors='ignore')
    try: return b.decode('utf-8')
    except: return b.decode('utf-16',errors='ignore')
ruin=r'D:\g22\_newshop\server\GameServer64_ch1\data\db\Ruin'
t=dec(os.path.join(ruin,'ruin.xml'))
ruins=[]
for m in re.finditer(r'<ruin\s+id="(\d+)"\s+name="([^"]*)"\s+propclassid="(\d+)"\s+questid="(\d+)"',t):
    rid,name,pcid,qid=m.groups()
    body=t[m.end():t.find('</ruin>',m.end())]
    pf=re.search(r'<position\s+file="([^"]+)"',body)
    lt=re.search(r'<lifetime\s+discovered="(\d+)"\s+open="(\d+)"',body)
    dun=re.findall(r'<dungeon\s+name="([^"]*)"\s+condition="([^"]*)"',body)
    ruins.append({'id':int(rid),'name':name,'propclassid':pcid,'questid':qid,'file':pf.group(1) if pf else None,
                  'lifetime':lt.groups() if lt else None,'dungeons':dun})
print('ruin.xml 定义遗迹数',len(ruins))
for r in ruins:
    n=0
    if r['file'] and os.path.exists(os.path.join(ruin,r['file'])):
        ft=dec(os.path.join(ruin,r['file']))
        n=len(re.findall(r'<relic\s',ft))
    print(' ruin %-2d %-28s propclass=%s quest=%s file=%-38s position条目=%s lifetime=%s dungeons=%d'%(
        r['id'],r['name'],r['propclassid'],r['questid'],r['file'],n,r['lifetime'],len(r['dungeons'])))
# 是否有 ruin id 与 name 不对应 / propclassid 是否存在
pdb=dec(r'D:\g22\_newshop\server\GameServer64_ch1\data\db\PropDB.xml')
pids=set(re.findall(r'<PropClass[^>]*ClassID="(\d+)"',pdb))
print('\nruin propclassid 不在 PropDB:',[r['id'] for r in ruins if r['propclassid'] not in pids])
# questid 是否存在
qfiles=set()
for d in ['Quest','GameQuest','GameQuest\\Exploration']:
    p=os.path.join(r'D:\g22\_newshop\server\GameServer64_ch1\data\db',d)
    for f in os.listdir(p):
        m=re.match(r'(\d+)',f)
        if m: qfiles.add(m.group(1))
print('ruin questid 找不到定义:',[(r['id'],r['questid']) for r in ruins if r['questid'] not in qfiles])
# RelicPositions 里的 position 组 vs ruin 引用
rp=dec(os.path.join(ruin,'RelicPositions.xml'))
groups={}
for m in re.finditer(r'<relic_position\s+file="([^"]+)"\s*>(.*?)</relic_position>',rp,flags=re.S):
    groups[m.group(1)]=len(re.findall(r'<relic\s',m.group(2)))
print('\nRelicPositions 组数',len(groups),'其中条目数前 10:',sorted(groups.items(),key=lambda x:-x[1])[:10])
miss=[r['file'] for r in ruins if r['file'] not in groups]
print('ruin 声明但 RelicPositions 无对应组:',miss)
