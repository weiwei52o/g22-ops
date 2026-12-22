import re,os,collections
def dec(p):
    b=open(p,'rb').read()
    if b[:2]==b'\xff\xfe': return b.decode('utf-16',errors='ignore')
    if b[:3]==b'\xef\xbb\xbf': return b[3:].decode('utf-8',errors='ignore')
    try: return b.decode('utf-8')
    except: return b.decode('utf-16',errors='ignore')

base=r'D:\g22\_newshop\server\GameServer64_ch1\data\db'
g=dec(os.path.join(base,'ExplorationQuestGenerator.xml'))
feats=re.findall(r'<feature\s+feature="([^"]+)"\s+check="([^"]*)"',g)
print('生成器 feature 块:',feats)
# 按 feature 块切分
blocks=re.split(r'(<feature\s+feature="[^"]+"\s+check="[^"]*">)',g)
cur=None; per={}
for seg in blocks:
    m=re.match(r'<feature\s+feature="([^"]+)"',seg)
    if m: cur=m.group(1); per.setdefault(cur,set()); continue
    if cur is None: continue
    for q in re.findall(r'<quest\s+id="(\d+)"',seg):
        per[cur].add(q)
allref=set()
for k,v in per.items():
    print('  %-32s quest 引用 %d'%(k,len(v)))
    allref|=v
print('合计唯一 quest 引用',len(allref))

# GameQuest\Exploration 实际文件
exp_dir=os.path.join(base,'GameQuest','Exploration')
files=os.listdir(exp_dir)
fids={}
for f in files:
    m=re.match(r'(\d+)_',f)
    if m: fids[m.group(1)]=f
print('GameQuest\\Exploration 文件数',len(files),'带数字前缀',len(fids))

# 全库 quest id 索引（所有 GameQuest 与 Quest 子目录文件名前缀 + 内部 id）
def collect(root):
    s={}
    for dp,dn,fn in os.walk(root):
        for f in fn:
            if not f.lower().endswith('.xml'): continue
            m=re.match(r'(\d+)[_\.]',f)
            if m: s[int(m.group(1))]=os.path.join(dp,f)
    return s
gq=collect(os.path.join(base,'GameQuest'))
qu=collect(os.path.join(base,'Quest'))
print('GameQuest 全库 id',len(gq),' Quest 全库 id',len(qu))

miss=[q for q in sorted(allref) if int(q) not in gq and int(q) not in qu]
print('\n生成器引用但全库找不到的 quest:',len(miss))
for q in miss[:40]: print('   ',q)
notinexp=[q for q in sorted(allref) if int(q) not in fids]
print('\n引用存在但不在 GameQuest\\Exploration 目录里的:',len(notinexp))
for q in notinexp[:15]: print('   ',q, gq.get(int(q)) or qu.get(int(q)))
unused=[k for k in fids if int(k) not in allref]
print('\nExploration 目录里有文件但生成器未引用:',len(unused))
for k in sorted(unused)[:15]: print('   ',k,fids[k])