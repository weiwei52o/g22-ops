import os, xml.etree.ElementTree as ET, collections
ROOT=r'D:\MabinogiPotato'
pets=ET.parse(r'D:\g22\_tools\_pk_petracedesc.xml').getroot().findall('Pet')
IMG=os.path.join(ROOT,r'data\gfx\image')
files={f.lower() for f in os.listdir(IMG)}
def state(q):
    ci=q.get('Card_Icon')
    if not ci: return '无图标字段'
    base=os.path.basename(ci).lower()
    if os.path.exists(os.path.join(ROOT, ci.replace('/',os.sep))): return '有'
    if base in files: return '大小写不一致'
    if base[1:] in files: return '多G笔误'
    return '文件不存在'
c=collections.Counter(state(q) for q in pets)
print('包内 663 条图标状态:', c.most_common())
print('--- 无图标明细 ---')
for q in pets:
    s=state(q)
    if s!='有': print(' ', q.get('ID'), s, (q.get('Card_Icon') or ''), '|', (q.get('Init_Desc') or '')[:24])
