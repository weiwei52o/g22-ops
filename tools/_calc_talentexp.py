# -*- coding: utf-8 -*-
import re, collections
p=r"D:\g22\_newshop\server\GameServer64_ch1\data\db\talentexp.xml"
t=open(p,"rb").read().decode("utf-16")
rows=re.findall(r'<talentexp\s+([^>]+?)\s*/>',t)
recs=[dict(re.findall(r'(\w+)="([^"]*)"',r)) for r in rows]
tcols=['lance','combat','archery','magic','bless','battlealchemy','transmutealchemy','fight','music','cook','blacksmith','sewing','pharmacy','commerce','carpentry','travel','puppet','dualgun','ninja','chainslash']
skills=collections.defaultdict(list)
for d in recs: skills[d["skillid"]].append(d)
tot_max=collections.Counter(); tot_sum=collections.Counter()
for sid,lst in skills.items():
    mx=max(int(x["skilllevel"]) for x in lst)
    top=[x for x in lst if int(x["skilllevel"])==mx][0]
    for c in tcols:
        if c in top and top[c].lstrip("-").isdigit(): tot_max[c]+=int(top[c])
        for x in lst:
            if c in x and x[c].lstrip("-").isdigit(): tot_sum[c]+=int(x[c])
print("个技能 %d，记录 %d"%(len(skills),len(recs)))
print("%-18s %12s %14s"%("才能","满级累计值","全行求和"))
for c in tcols:
    print("%-18s %12d %14d"%(c,tot_max[c],tot_sum[c]))
lv=[1000,10000,25000,40000,60000,80000,100000,120000,140000,160000,190000,220000,250000,300000,350000]
print("\n才能15级累计需求: %d   (×2 后: %d)"%(sum(lv),sum(lv)*2))
print("\n对比：全技能练满可提供的经验 vs 15级需求")
for c in tcols:
    if tot_max[c]:
        print("  %-18s 供给=%8d  需求=%7d  余量=%6.2f 倍"%(c,tot_max[c],sum(lv),tot_max[c]/sum(lv)))
