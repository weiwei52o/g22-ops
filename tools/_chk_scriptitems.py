import re, os
p = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml"
raw = open(p,'rb').read()
text = raw[3:].decode('utf-8') if raw[:3]==b'\xef\xbb\xbf' else raw.decode('utf-8', errors='replace')

sdir = r"D:\g22\_newshop\server\GameServer64_ch1\data\script\Event\Item"
have = set()
for f in os.listdir(sdir):
    m = re.match(r'item(\d+)\.mint$', f.lower())
    if m: have.add(int(m.group(1)))

items = re.findall(r'<Mabi_Item ID="(\d+)"([^>]*)/>', text)
print("物品总数:", len(items))
need = []
for iid, attrs in items:
    if '/script/' in attrs:
        need.append((int(iid), attrs))
print("Category 含 /script/ 的物品:", len(need))
missing = [(i,a) for i,a in need if i not in have]
print("缺少 .mint 文件:", len(missing))

def nm(a):
    m = re.search(r'Text_Name0="([^"]*)"', a)
    return m.group(1) if m else ''
for i,a in missing[:80]:
    print(f"  {i} name={nm(a)[:40]}")
