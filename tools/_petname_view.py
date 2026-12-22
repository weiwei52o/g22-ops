import json
d = json.load(open(r'D:\g22\_tools\_petnames_step1.json', encoding='utf-8'))
res = d['resolved']
kinds = {}
for pid, (name, src) in res.items():
    kinds[src] = kinds.get(src, 0) + 1
print(kinds)
same = [(p, v) for p, v in res.items() if v[1] == '已有同键中文']
print('同键命中', same[:5])
# 名字重复情况
from collections import Counter
c = Counter(v[0] for v in res.values())
print('唯一名字数', len(c), '最多重复', c.most_common(8))
print('样例', [(p, res[p][0]) for p in list(res)[:15]])
