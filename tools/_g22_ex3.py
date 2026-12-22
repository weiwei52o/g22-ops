import re,os,collections
def dec(p):
    b=open(p,'rb').read()
    if b[:2]==b'\xff\xfe': return b.decode('utf-16',errors='ignore')
    if b[:3]==b'\xef\xbb\xbf': return b[3:].decode('utf-8',errors='ignore')
    try: return b.decode('utf-8')
    except: return b.decode('utf-16',errors='ignore')

base=r'D:\g22\_newshop\server\GameServer64_ch1\data\db'
exp=dec(os.path.join(base,'ExploreExpTable.xml'))
rows=re.findall(r'<Prop\s+CLS_ID\s*=\s*"(\d+)"\s+Discovery_Exp\s*=\s*"(\d+)"\s+Sketch_Exp\s*=\s*"(\d+)"\s+Sketch_Reduce\s*=\s*"(\d+)"\s+Sketch_Recharge\s*=\s*"(\d+)"\s*/>',exp)
print('ExploreExpTable 解析到',len(rows),'条；总 <Prop 出现',exp.count('<Prop '))
ids=[r[0] for r in rows]
dup=[k for k,v in collections.Counter(ids).items() if v>1]
print('重复 CLS_ID:',len(dup),dup[:10])
bad=[r for r in rows if r[1]=='0']
print('Discovery_Exp=0 的条目:',len(bad),bad[:5])
import statistics
d=[int(r[1]) for r in rows]
print('Discovery_Exp 分布',collections.Counter(d).most_common(10))
print('Sketch_Exp 分布',collections.Counter(int(r[2]) for r in rows).most_common(6))
print('Sketch_Reduce 非零',sum(1 for r in rows if r[3]!='0'),'Sketch_Recharge 非零',sum(1 for r in rows if r[4]!='0'))
print('CLS_ID 范围',min(int(i) for i in ids),max(int(i) for i in ids))

# PropDB
pdb=dec(os.path.join(base,'PropDB.xml'))
pids=set(re.findall(r'<Prop\s+ID\s*=\s*"(\d+)"',pdb))
print('\nPropDB Prop 条目',len(pids),'(出现',pdb.count('<Prop '),')')
miss_in_propdb=[i for i in ids if i not in pids]
print('ExploreExpTable 中 CLS_ID 不在 PropDB:',len(miss_in_propdb),miss_in_propdb[:20])

# Ruin 目录中引用的 prop
ruin=os.path.join(base,'Ruin')
refs=collections.Counter()
pat=re.compile(r'(?:PropID|prop_id|Prop_ID|propID|id)\s*=\s*"(\d{4,6})"')
for f in os.listdir(ruin):
    if not f.lower().endswith('.xml'): continue
    t=dec(os.path.join(ruin,f))
    for m in re.findall(r'(\d{4,6})',t):
        refs[m]+=1
print('\nRuin 目录 xml 数量',len([f for f in os.listdir(ruin) if f.endswith(".xml")]))
print('Ruin 引用数字集合大小',len(refs))
withExp=set(ids)
ruin_ids=set(refs)
print('Ruin 数字 ∩ ExploreExpTable:',len(ruin_ids&withExp))
print('Ruin 数字 ∩ PropDB:',len(ruin_ids&pids))