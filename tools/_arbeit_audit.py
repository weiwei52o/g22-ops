import re, os, glob, pickle, collections
DB = r"D:\g22\_newshop\server\GameServer64_ch1\data\db"
ids, cats = pickle.load(open(r"D:\g22\_tools\_itemidx.pkl","rb"))
files=glob.glob(DB+r"\Arbeit\*.xml")
print("files",len(files))
bad=collections.Counter(); samples={}
codes=collections.Counter()
for f in files:
    b=open(f,"rb").read()
    s=b.decode("utf-16") if b[:2]==b'\xff\xfe' else b.decode("utf-8-sig")
    for m in re.finditer(r'\b(gatheritem|getitem|equipitem|useitem|delitem|giveitem|collectitem|objitem)\s*\(\s*(\d+)', s):
        codes[m.group(1)]+=1
        if m.group(2) not in ids:
            bad[(os.path.basename(f),m.group(1),m.group(2))]+=1
print("item 类指令:",codes)
print("不存在的道具引用:",len(bad))
for k,v in list(bad.most_common(40)): print("  ",k,v)
