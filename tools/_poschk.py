import re
p=r"D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml"
raw=open(p,'rb').read()
txt=raw.decode('utf-16','ignore') if raw[:2]==b'\xff\xfe' else raw.decode('utf-8-sig','ignore')
rows=[]
for m in re.finditer(r'<Pet\b[^>]*>',txt):
    t=m.group(0)
    pid=re.search(r'ID\s*=\s*"(\d+)"',t)
    pi=re.search(r'position_index\s*=\s*"(\d+)"',t)
    if pid: rows.append((int(pid.group(1)), int(pi.group(1)) if pi else -1))
def rng(a,b):
    sel=[r for r in rows if a<=r[0]<=b]
    if not sel: return "无"
    idx=[x[1] for x in sel]
    return f"n={len(sel)} position_index {min(idx)}~{max(idx)}"
print("伙伴 730201~730210 :", rng(730201,730210))
print("普通宠物 200001~511002 :", rng(200001,511002))
print("490301~490320:", [r for r in rows if 490301<=r[0]<=490320])
print("490312 条目:", [r for r in rows if r[0]==490312])
print("202101 条目:", [r for r in rows if r[0]==202101])
# 统计 position_index >= 1295 的数量与ID范围
big=[r for r in rows if r[1]>=1295]
print("position_index>=1295 的条目数:", len(big), "ID样本:", [x[0] for x in big[:12]])
