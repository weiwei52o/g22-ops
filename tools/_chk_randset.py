import re
def load(p):
    raw=open(p,'rb').read()
    if raw[:2]==b'\xff\xfe': return raw[2:].decode('utf-16-le','replace')
    if raw[:3]==b'\xef\xbb\xbf': return raw[3:].decode('utf-8','replace')
    return raw.decode('utf-8','replace')

srv = set(int(x) for x in re.findall(r'<Mabi_Item ID="(\d+)"', load(r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml')))
t = load(r'D:\g22\_newshop\server\GameServer64_ch1\data\db\RandomItemSet.xml')

# 按 <Set id="N">...</Set> 切
sets = re.findall(r'<Set id="(\d+)"[^>]*>(.*?)</Set>', t, re.S)
print("Set 总数:", len(sets))
bad_sets = []
for sid, body in sets:
    ids = set(int(x) for x in re.findall(r'(?:ItemID="|id:)(\d+)', body))
    ids.discard(2000)
    miss = sorted(i for i in ids if i not in srv)
    if miss:
        bad_sets.append((sid, len(ids), miss))
print("含缺失物品的 Set 数:", len(bad_sets))
for sid, tot, miss in bad_sets[:25]:
    print(f"  Set {sid}: 共{tot}项, 缺{len(miss)} -> {miss[:12]}")
