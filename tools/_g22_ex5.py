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
    a=m.group(1); cid=re.search(r'ClassID="(\d+)"',a)
    if cid:
        nm=re.search(r'ClassName="([^"]*)"',a)
        pcls[cid.group(1)]={'name':nm.group(1) if nm else '','raw':a}

exp=dec(os.path.join(base,'ExploreExpTable.xml'))
parts=re.split(r'(<feature[^>]*>)',exp); blocks={}; cur=None
for s in parts:
    if s.startswith('<feature'): cur=s; blocks[cur]={}
    elif cur:
        for m in re.finditer(r'CLS_ID\s*=\s*"(\d+)"\s+Discovery_Exp\s*=\s*"(\d+)"\s+Sketch_Exp\s*=\s*"(\d+)"',s):
            blocks[cur][m.group(1)]=(int(m.group(2)),int(m.group(3)))
kT=[k for k in blocks if 'true' in k][0]
expT=blocks[kT]

ri=re.sub(r'<!--.*?-->','',dec(os.path.join(ruin,'RelicInfo.xml')),flags=re.S)
relics={}
for m in re.finditer(r'<relic\s+id="(\d+)"([^>]*)>',ri):
    rid=int(m.group(1)); attrs=m.group(2)
    cid=re.search(r'classid="(\d+)"',attrs); typ=re.search(r'type="([^"]*)"',attrs)
    relics[rid]={'classid':cid.group(1) if cid else '','type':typ.group(1) if typ else ''}

# RelicPositions 内联
rp=dec(os.path.join(ruin,'RelicPositions.xml'))
placed=collections.Counter(); perfile={}
for m in re.finditer(r'<relic_position\s+file="([^"]+)"\s*>(.*?)</relic_position>',rp,flags=re.S):
    f=m.group(1); body=m.group(2)
    ids=[int(x) for x in re.findall(r'<relic\s+id="(\d+)"',body)]
    perfile[f]=ids
    for i in ids: placed[i]+=1
print('RelicPositions 内联 position 组',len(perfile),'引用 relic 唯一数',len(placed),'总引用',sum(placed.values()))
print('position 引用但 RelicInfo 未定义:',sorted(i for i in placed if i not in relics)[:20])
print('RelicInfo 有但未被放置:',len([i for i in relics if i not in placed]))

# 放置的 relic 的 classid 情况
pc=collections.Counter()
for i in placed:
    r=relics.get(i)
    if r: pc[r['classid']]+=1
print('\n被放置 relic 的唯一 classid',len(pc))
noexp=sorted([c for c in pc if c and c not in expT], key=lambda x:int(x))
print('被放置但无探索经验条目的 classid:',len(noexp))
for c in noexp:
    print('  classid',c,'个数',pc[c],'PropDB:',pcls.get(c,{}).get('name','<不存在>'),'类型',collections.Counter(relics[i]['type'] for i in placed if relics.get(i) and relics[i]['classid']==c))
print()
print('== 不在 PropDB 的 classid 明细 ==')
for c in ['120013','150302','220003','22000','24777','24871','269','304','329','40211','41008','41105','41273','41283','41379','41866']:
    ids=[i for i in placed if relics.get(i) and relics[i]['classid']==c]
    print(' classid',c,'放置',len(ids),'例',ids[:5],'类型',collections.Counter(relics[i]['type'] for i in ids),'PropDB名',pcls.get(c,{}).get('name','<不存在>'),'有EXP',c in expT)
json.dump({'perfile':perfile},open(r'D:\g22\_tools\_ex_pos.json','w'),ensure_ascii=False)