import re, os
p = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml"
raw = open(p,'rb').read()
text = raw[3:].decode('utf-8') if raw[:3]==b'\xef\xbb\xbf' else raw.decode('utf-8', errors='replace')
items = {}
for iid, attrs in re.findall(r'<Mabi_Item ID="(\d+)"([^>]*)/>', text):
    items[int(iid)] = attrs
sdir = r"D:\g22\_newshop\server\GameServer64_ch1\data\script\Event\Item"
have = set()
for f in os.listdir(sdir):
    m = re.match(r'item(\d+)\.mint$', f.lower())
    if m: have.add(int(m.group(1)))

rows = [l.split('\t') for l in open(r"D:\g22\_tools\_onsale_items.tsv", encoding='utf-8').read().splitlines() if l.strip()]
bad = []
for f in rows:
    cid = int(f[3])
    a = items.get(cid, '')
    if '/script/' in a and cid not in have:
        nm = re.search(r'Text_Name0="([^"]*)"', a)
        bad.append((f[0], f[1], cid, nm.group(1) if nm else ''))
print("商城在售道具里：脚本类且缺 mint =", len(bad))
for b in bad: print("  ", b)
