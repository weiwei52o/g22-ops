import re,os,collections
def dec(p):
    b=open(p,'rb').read()
    if b[:2]==b'\xff\xfe': return b.decode('utf-16',errors='ignore')
    if b[:3]==b'\xef\xbb\xbf': return b[3:].decode('utf-8',errors='ignore')
    try: return b.decode('utf-8')
    except: return b.decode('utf-16',errors='ignore')
q=dec(r'D:\MabinogiPotato\data\local\xml\quest.china.txt')
keys=set()
for ln in q.splitlines():
    if not ln.strip(): continue
    kv=ln.split('\t')
    if len(kv)>=2: keys.add(kv[0].strip())
print('客户端 quest.china 键数',len(keys))

base=r'D:\g22\_newshop\server\GameServer64_ch1\data\db'
expdir=os.path.join(base,'GameQuest','Exploration')
g=dec(os.path.join(base,'ExplorationQuestGenerator.xml'))
refq=sorted(set(re.findall(r'<quest\s+id="(\d+)"',g)))
idx={}
for f in os.listdir(expdir):
    m=re.match(r'(\d+)',f)
    if m: idx.setdefault(m.group(1),f)
missing=collections.Counter(); sample={}
files=0
for qid in refq:
    f=idx.get(qid)
    if not f: continue
    files+=1
    t=dec(os.path.join(expdir,f))
    for k in set(re.findall(r'_LT\[(xml\.quest\.[^\]]+)\]',t)):
        key=k.replace('xml.quest.','')
        if key not in keys:
            missing[k]+=1; sample.setdefault(k,(qid,f))
print('扫描探索任务文件',files,'缺失本地化键',len(missing),'总引用次数',sum(missing.values()))
for k,c in list(missing.items())[:20]: print('  ',k,c,sample[k])

# 探险公会日常 1339-1359
qd=os.path.join(base,'Quest')
mine=[f for f in os.listdir(qd) if re.match(r'13(3[9]|[4-5]\d)_',f)]
miss2=collections.Counter()
for f in mine:
    t=dec(os.path.join(qd,f))
    for k in set(re.findall(r'_LT\[(xml\.quest\.[^\]]+)\]',t)):
        key=k.replace('xml.quest.','')
        if key not in keys: miss2[k]+=1
print('\n探险公会日常',len(mine),'个文件，缺失键',len(miss2),list(miss2)[:10])