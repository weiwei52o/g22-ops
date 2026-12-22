import re,os,collections,json
def dec(p):
    b=open(p,'rb').read()
    if b[:2]==b'\xff\xfe': return b.decode('utf-16',errors='ignore')
    if b[:3]==b'\xef\xbb\xbf': return b[3:].decode('utf-8',errors='ignore')
    try: return b.decode('utf-8')
    except: return b.decode('utf-16',errors='ignore')
base=r'D:\g22\_newshop\server\GameServer64_ch1\data\db'

# itemdb id 集合
it=dec(os.path.join(base,'itemdb.xml'))
ids=set(re.findall(r'<Item\s+ID\s*=\s*"(\d+)"',it))
if not ids: ids=set(re.findall(r'ID\s*=\s*"(\d+)"',it))
print('itemdb 解析到 ID',len(ids),'（<Item 出现',it.count('<Item '),'）')

# NPC 名字
npc=dec(os.path.join(base,'NPC.xml'))
npcn=set(re.findall(r'name="([^"]+)"',npc))
print('NPC.xml name 数',len(npcn))
print('NPC.xml 中 rano_patrol_01:', 'rano_patrol_01' in npcn, ' alexina:','alexina' in npcn,'Lambert:','Lambert' in npcn)

qd=os.path.join(base,'Quest')
files=sorted(os.listdir(qd))
mine=[f for f in files if re.match(r'1(339|3[4-5]\d)_',f)]
print('\n探险公会日常任务文件',len(mine))
bad_items=collections.Counter(); bad_npc=collections.Counter()
for f in mine:
    t=dec(os.path.join(qd,f))
    qid=re.search(r'<quest\s+id="(\d+)"',t).group(1)
    feat=re.search(r'<quest\s+id="\d+"\s+feature="([^"]*)"',t)
    res=re.findall(r'<result[^>]*code="([^"]+)"',t)
    obj=re.findall(r'<objective[^>]*code="([^"]+)"',t)
    def items(codes):
        out=[]
        for c in codes:
            m=re.match(r'getitem\((\d+)',c)
            if m: out.append(int(m.group(1)))
        return out
    ri=items([r for r in res])
    miss=[i for i in ri if str(i) not in ids]
    bad_items.update(miss)
    nps=[re.match(r'talkto\(([^)]+)\)',o).group(1) for o in obj if o.startswith('talkto(')]
    nmiss=[n for n in nps if n not in npcn]
    bad_npc.update(nmiss)
    print(' %s feat=%s obj=%s res=%s| 缺物品%s 缺NPC%s'%(qid, feat.group(1) if feat else '-', obj, res, miss, nmiss))

# 935 探索任务板的奖励物品
gen=dec(os.path.join(base,'ExplorationQuestGenerator.xml'))
refq=sorted(set(re.findall(r'<quest\s+id="(\d+)"',gen)))
expdir=os.path.join(base,'GameQuest','Exploration')
allf={}
for f in os.listdir(expdir): allf[f]=f
print('\n生成器引用 quest',len(refq))
missq=[]; missitem=collections.Counter(); nofile=[]
for q in refq:
    t=None
    for f in os.listdir(expdir):
        if f.startswith(q): 
            t=dec(os.path.join(expdir,f)); break
    if t is None: nofile.append(q); continue
    for c in re.findall(r'<result[^>]*code="([^"]+)"',t):
        m=re.match(r'getitem\((\d+)',c)
        if m and m.group(1) not in ids: missitem[m.group(1)]+=1
print('找不到任务文件',len(nofile),nofile[:10])
print('奖励物品不存在于 itemdb:',len(missitem),missitem.most_common(20))