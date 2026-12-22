import re,os,collections,json
def dec(p):
    b=open(p,'rb').read()
    if b[:2]==b'\xff\xfe': return b.decode('utf-16',errors='ignore')
    if b[:3]==b'\xef\xbb\xbf': return b[3:].decode('utf-8',errors='ignore')
    try: return b.decode('utf-8')
    except: return b.decode('utf-16',errors='ignore')
base=r'D:\g22\_newshop\server\GameServer64_ch1\data\db'
def ids(path,pat):
    t=dec(path); return set(re.findall(pat,t))
items=ids(os.path.join(base,'itemdb.xml'),r'ID\s*=\s*"(\d+)"')
props=ids(os.path.join(base,'PropDB.xml'),r'<PropClass[^>]*ClassID="(\d+)"')
kw=dec(os.path.join(base,'Keyword.xml'))
kws=set(re.findall(r'KeywordID="(\d+)"',kw))
mon=dec(os.path.join(base,'monster.xml'))
# race id 出现形式
races=set(re.findall(r'RaceID="(\d+)"',mon))
print('items',len(items),'props',len(props),'keywords',len(kws),'monsters',len(races))
print('monster.xml 头:',re.sub(r'\s+',' ',mon[:400]))

g=dec(os.path.join(base,'ExplorationQuestGenerator.xml'))
refq=sorted(set(re.findall(r'<quest\s+id="(\d+)"',g)),key=int)
expdir=os.path.join(base,'GameQuest','Exploration')
idx={}
for f in os.listdir(expdir):
    m=re.match(r'(\d+)',f)
    if m: idx.setdefault(m.group(1),f)
bad=collections.defaultdict(list)
cnt=collections.Counter()
for q in refq:
    f=idx.get(q)
    if not f: continue
    t=dec(os.path.join(expdir,f))
    for c in re.findall(r'<objective[^>]*code="([^"]+)"',t)+re.findall(r'<result[^>]*code="([^"]+)"',t):
        fn=re.match(r'(\w+)\(',c)
        if not fn: continue
        fn=fn.group(1); args=c[c.find('(')+1:c.rfind(')')].split(',')
        a=[x.strip() for x in args]
        if fn in ('gatheritem','giveitem','getitem','collectitem') and a and a[0].isdigit():
            cnt['item']+=1
            if a[0] not in items: bad['item缺失'].append((q,c))
        elif fn in ('kill','sketchmonstercomplete','givemonstersketch') and a and a[0].isdigit():
            cnt['monster']+=1
            if a[0] not in races: bad['monster缺失'].append((q,c))
        elif fn in ('sketchpropcomplete','givepropsketch','touchprop','discover') and a and a[0].isdigit():
            cnt['prop']+=1
            if a[0] not in props: bad['prop缺失'].append((q,c))
        elif fn=='getkeyword' and a and a[0].isdigit():
            cnt['keyword']+=1
            if a[0] not in kws: bad['keyword缺失'].append((q,c))
print('校验计数',dict(cnt))
for k,v in bad.items():
    print('\n==',k,len(v))
    for x in v[:15]: print('   ',x)
json.dump({k:v for k,v in bad.items()},open(r'D:\g22\_tools\_ex_bad.json','w'),ensure_ascii=False)
