# -*- coding: utf-8 -*-
p = r'D:\g22\_newshop\server\GameServer64_ch1\data\db\Skill\SkillLevelDescription.xml'
t = open(p, encoding='utf-16').read()
lines = t.splitlines()
print('总行', len(lines))
# 打印结构样例前 6 行已看过；找 Rest 标签
for i, l in enumerate(lines):
    if 'Rest' in l or 'rest' in l.lower() and 'Rest' in l:
        print(i, repr(l[:300]))
        break
# 找含 10004 的行上下文
for i, l in enumerate(lines):
    if '10004' in l:
        print('--- 10004 at', i)
        for j in range(max(0, i - 2), min(len(lines), i + 2)):
            print(j, repr(lines[j][:300]))
        break
