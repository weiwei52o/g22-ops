# -*- coding: utf-8 -*-
import re
def load(p):
    raw=open(p,"rb").read()
    for enc in ("utf-16","utf-8-sig","gbk"):
        try: return raw.decode(enc)
        except Exception: pass
    return raw.decode("utf-8","replace")
p=r"D:\g22\_newshop\server\GameServer64_ch1\data\db\BasicEventList.xml"
t=load(p)
# 打印所有 Event 行（单行自闭合）
evs=re.findall(r'<Event\s[^>]*>', t)
print("Event 总数", len(evs))
print("\n== 引用 353 / 814 / 807 的事件 ==")
for e in evs:
    if any(x in e for x in ('.353"','.814"','.807"','.352"','.354"')):
        print(e[:400])
print("\n== name 含 attend 的全部（完整） ==")
for e in evs:
    if 'attend' in e.lower():
        print(e[:500])
