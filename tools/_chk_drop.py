import re, os

def load(p):
    raw=open(p,'rb').read()
    if raw[:2]==b'\xff\xfe': return raw[2:].decode('utf-16-le','replace')
    if raw[:3]==b'\xef\xbb\xbf': return raw[3:].decode('utf-8','replace')
    return raw.decode('utf-8','replace')

srv_text = load(r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml')
srv = set(int(x) for x in re.findall(r'<Mabi_Item ID="(\d+)"', srv_text))
cli_text = load(r'D:\g22\_tmp_clientdb\itemdb_client.xml')
cli = set(int(x) for x in re.findall(r'<Mabi_Item ID="(\d+)"', cli_text))

base = r'D:\g22\_newshop\server\GameServer64_ch1\data\db'
files = ['ItemDropType.xml','ShadowMissionItemDropTable.xml','ShadowMissionItemDropTable2.xml',
         'DungeonExtraItemDropTable.xml','RandomItemSet.xml','CompensationTable.xml','EventReward.xml']

for fn in files:
    p = os.path.join(base, fn)
    if not os.path.exists(p):
        print(fn, "不存在"); continue
    t = load(p)
    ids = set(int(x) for x in re.findall(r'id:(\d+)', t))
    ids.discard(2000)  # 金币
    miss_srv = sorted(i for i in ids if i not in srv)
    miss_cli = sorted(i for i in ids if i not in cli)
    print(f"{fn}: 引用 {len(ids)} 个物品ID | 服务端缺 {len(miss_srv)} | 客户端缺(会问号) {len(miss_cli)}")
    if miss_srv:
        print("   服务端缺:", miss_srv[:20])
    if miss_cli:
        print("   客户端缺:", miss_cli[:30])
