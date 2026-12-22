import re,os,collections,json
def dec(p):
    b=open(p,'rb').read()
    if b[:2]==b'\xff\xfe': return b.decode('utf-16',errors='ignore')
    if b[:3]==b'\xef\xbb\xbf': return b[3:].decode('utf-8',errors='ignore')
    try: return b.decode('utf-8')
    except: return b.decode('utf-16',errors='ignore')

base=r'D:\g22\_newshop\server\GameServer64_ch1\data\db'
ruin=os.path.join(base,'Ruin')

pdb=dec(os.path.join(base,'PropDB.xml'))
pcls={}
for m in re.finditer(r'<PropClass\s+([^>]*)/>',pdb):
    a=m.group(1)
    cid=re.search(r'ClassID="(\d+)"',a)
    if cid: pcls[cid.group(1)]=a
print('PropDB PropClass 条目',len(pcls))

exp=dec(os.path.join(base,'ExploreExpTable.xml'))
parts=re.split(r'(<feature[^>]*>)',exp)
blocks={}; cur=None
for s in parts:
    if s.startswith('<feature'):
        cur=s; blocks[cur]={}
    elif cur:
        for m in re.finditer(r'CLS_ID\s*=\s*"(\d+)"\s+Discovery_Exp\s*=\s*"(\d+)"\s+Sketch_Exp\s*=\s*"(\d+)"',s):
            blocks[cur][m.group(1)]=(int(m.group(2)),int(m.group(3)))
kT=[k for k in blocks if 'true' in k][0]; kF=[k for k in blocks if 'false' in k][0]
expT=blocks[kT]; expF=blocks[kF]

ri=re.sub(r'<!--.*?-->','',dec(os.path.join(ruin,'RelicInfo.xml')),flags=re.S)
relics={}
for m in re.finditer(r'<relic\s+id="(\d+)"([^>]*)>',ri):
    rid=int(m.group(1)); attrs=m.group(2)
    cid=re.search(r'classid="(\d+)"',attrs)
    typ=re.search(r'type="([^"]*)"',attrs)
    relics[rid]={'classid':cid.group(1) if cid else '','type':typ.group(1) if typ else ''}
cls=collections.Counter(v['classid'] for v in relics.values() if v['classid'])
print('RelicInfo 唯一 classid',len(cls))
nocls=[(r,v['type']) for r,v in relics.items() if not v['classid']]
print('无 classid 的 relic:',len(nocls),collections.Counter(t for _,t in nocls))
miss_prop=sorted(c for c in cls if c not in pcls)
print('relic classid 不在 PropDB:',len(miss_prop),miss_prop)
miss_exp=sorted(c for c in cls if c not in expT)
print('relic classid 不在 ExploreExp(true):',len(miss_exp),[(c,cls[c]) for c in miss_exp])
miss_expF=sorted(c for c in cls if c not in expF)
print('relic classid 不在 ExploreExp(false):',len(miss_expF),miss_expF)
zero=[c for c in cls if c in expT and expT[c][0]==0]
print('relic classid Discovery_Exp=0(true):',len(zero),sorted(zero))
extra=sorted(c for c in expT if c not in cls)
print('ExploreExp 有但无 relic 引用:',len(extra),extra)
print('ExploreExp 中不在 PropDB 的 classid 数:',len([c for c in expT if c not in pcls]))

rp=dec(os.path.join(ruin,'RelicPositions.xml'))
posfiles=re.findall(r'<relic_position\s+file="([^"]+)"',rp)
missing_files=[f for f in posfiles if not os.path.exists(os.path.join(ruin,f))]
print('RelicPositions 声明文件',len(posfiles),'缺失',len(missing_files),missing_files[:10])
refs=collections.Counter()
for f in posfiles:
    p=os.path.join(ruin,f)
    if not os.path.exists(p): continue
    t=dec(p)
    for m in re.finditer(r'<relic\s+id="(\d+)"',t): refs[int(m.group(1))]+=1
print('position 引用 relic 唯一数',len(refs),'总引用',sum(refs.values()))
orphan=sorted(r for r in refs if r not in relics)
print('position 引用但 RelicInfo 未定义:',len(orphan),orphan[:20])
unused=sorted(r for r in relics if r not in refs)
print('RelicInfo 定义但未被引用:',len(unused),unused[:20])
json.dump({'relics':{str(k):v for k,v in relics.items()},'refs':{str(k):v for k,v in refs.items()}},
          open(r'D:\g22\_tools\_ex_relics.json','w'),ensure_ascii=False)