# -*- coding: utf-8 -*-
"""校验：house 的 npc.xml 去掉 3 个 _shangdian 节点后，是否与 ch1 完全一致。"""
import re

def rd(p):
    b = open(p, 'rb').read()
    if b[:3] == b'\xef\xbb\xbf': return b.decode('utf-8-sig')
    if b[:2] in (b'\xff\xfe', b'\xfe\xff'): return b.decode('utf-16')
    return b.decode('utf-8', 'replace')

ch1 = rd(r'D:\g22\_newshop\server\GameServer64_ch1\data\db\npc.xml')
hou = rd(r'D:\g22\_newshop\server\GameServer64_house\data\db\npc.xml')

# 删除 house 中的 3 个 _shangdian 节点（含前导缩进与行尾换行）
pat = re.compile(r'[ \t]*<npc name="_shangdian0[123]".*?</npc>\r?\n', re.S)
hou2, n = pat.subn('', hou)
print('house 删除节点数: %d   删后长度 %d，ch1 %d' % (n, len(hou2), len(ch1)))

def norm(t):
    t = t.replace('\r\n', '\n').replace('\r', '\n')
    return '\n'.join(x.rstrip() for x in t.split('\n')).strip()

same = norm(hou2) == norm(ch1)
print('删后与 ch1 完全一致: %s' % same)
if not same:
    import difflib
    a = norm(ch1).splitlines(); b = norm(hou2).splitlines()
    d = list(difflib.unified_diff(a, b, 'ch1', 'house-删后', n=1, lineterm=''))
    print('\n'.join(d[:40]))
    print('... 共 %d 行差异' % len(d))

# 顺带确认两边签到组状态
for nm, t in (('ch1', ch1), ('house', hou)):
    m = re.search(r'<npcgroup name="caravanjoe_DailyLoginEvent2014"[^>]*>', t)
    print('%s 签到NPC组: %s' % (nm, m.group(0) if m else '未找到'))
