import re, collections, os

def load_xml(p):
    raw = open(p, 'rb').read()
    for enc in ('utf-8-sig', 'utf-16', 'cp949'):
        try:
            return raw.decode(enc)
        except Exception:
            continue
    return raw.decode('utf-8', 'ignore')

db = r'D:\g22\_newshop\server\GameServer64_ch1\data\db'
for fn in ('NPC.xml', 'NpcInfo.xml', 'NPCScriptLink_KOR.xml'):
    p = os.path.join(db, fn)
    t = load_xml(p)
    # 抓每个元素块的 ID
    ids = re.findall(r'<(?:NPC|Npc|NpcInfo|NPCScriptLink)\b[^>]*\bID="(\d+)"', t)
    if not ids:
        ids = re.findall(r'\bID="(\d+)"', t)
    c = collections.Counter(ids)
    dup = {k: v for k, v in c.items() if v > 1}
    print(fn, '元素数', len(ids), '重复ID', len(dup))
    for k, v in list(dup.items())[:10]:
        print('    ID', k, '出现', v, '次')
    # 瑟娜/雪娜 搜索
    for kw in ('瑟娜', '雪娜'):
        idx = [m.start() for m in re.finditer(kw, t)]
        if idx:
            print('   含', kw, len(idx), '处')
            for i in idx[:3]:
                print('      ...', t[max(0, i - 120):i + 60].replace('\r', ' ').replace('\n', ' ')[-170:])