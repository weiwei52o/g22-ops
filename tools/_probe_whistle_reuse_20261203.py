# -*- coding: utf-8 -*-
"""口哨卡面复用探测：口哨商品名归一化后，与已有真实宠物卡图商品匹配。
输出命中率，不写库。
"""
import re, os

TSV   = r"D:\g22\_audit\whistle_146_20261203.tsv"
IMGDIR = r"D:\g22\_newshop\server\wwwroot\web\webshop\images\itemimg"
PETLIST = r"D:\g22\_audit\petcard_list_20261203.tsv"   # salecode~name~img

SUFFIX = ['召唤口哨', '召唤哨子', '的口哨', '口哨', '的哨子', '哨子', '召唤', '活动', '新手用']

def norm(n):
    s = n.strip()
    s = re.sub(r'\[[^\]]*\]|（[^）]*）|\([^)]*\)', '', s)
    s = re.sub(r'^\s*(宠物卡|伙伴卡|角色卡|宠物|伙伴)', '', s)
    s = re.sub(r'\((\d+)天\)|（(\d+)天）', '', s)
    s = s.replace(' ', '')
    changed = True
    while changed:
        changed = False
        for k in SUFFIX:
            if s.endswith(k) and len(s) > len(k):
                s = s[:-len(k)]; changed = True
        if s.startswith('活动'):
            s = s[2:]; changed = True
    return s.strip()

# 口哨清单
wh = []
for line in open(TSV, encoding='utf-8', errors='ignore'):
    p = line.rstrip('\n').split('~')
    if len(p) >= 4 and p[0].strip().isdigit():
        wh.append((p[0].strip(), p[2].strip(), p[3].strip()))

# 已有真实卡图：petcard_*.png 且不在 whistle 表里
have = {}
for f in os.listdir(IMGDIR):
    m = re.match(r'petcard_(\d+)\.png$', f)
    if m:
        have[m.group(1)] = f

# 读取宠物卡商品名
petn = {}
if os.path.exists(PETLIST):
    for line in open(PETLIST, encoding='utf-8', errors='ignore'):
        p = line.rstrip('\n').split('~')
        if len(p) >= 3 and p[0].strip().isdigit():
            petn[norm(p[1])] = (p[0].strip(), p[2].strip())

hit, miss = [], []
for code, name, old in wh:
    k = norm(name)
    if k in petn and petn[k][1].startswith('petcard_'):
        hit.append((code, name, k, petn[k][1]))
    else:
        miss.append((code, name, k))

print('口哨', len(wh), '按名命中', len(hit), '未命中', len(miss))
for h in hit[:15]:
    print('HIT', h)
print('--- 未命中前 20 ---')
for m in miss[:20]:
    print('MISS', m)
