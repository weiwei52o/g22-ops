# -*- coding: utf-8 -*-
import re, html, json
itemdb = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml"
racexml = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\Race.xml"
deadf = r"D:\g22\_backup\lemon_partner_fix_20261205\dead_products.txt"

# 1. 解析 itemdb: itemid -> pet_cardid
raw = open(itemdb, "rb").read().decode("utf-8-sig", "ignore")
pet_map = {}
for m in re.finditer(r'<Mabi_Item\s+ID="(\d+)"([^>]*?)/>', raw):
    iid = m.group(1); attrs = m.group(2)
    x = re.search(r'XML="([^"]*)"', attrs)
    if not x: continue
    xmlattr = html.unescape(x.group(1))
    p = re.search(r'pet_cardid="([^"]*)"', xmlattr)
    if p:
        pet_map[iid] = p.group(1)
print("itemdb 有 pet_cardid 的物品数:", len(pet_map))

# 2. 解析 Race.xml (UTF-16LE)
rawr = open(racexml, "rb").read()
if rawr[:2] == b"\xff\xfe":
    raws = rawr.decode("utf-16-le", "ignore")
else:
    raws = rawr.decode("utf-8", "ignore")
races = set(re.findall(r'<Race\s+ID="(\d+)"', raws))
print("Race 总数:", len(races))

# 3. 读死商品清单
items = []
for line in open(deadf, encoding="utf-8"):
    line = line.strip()
    if not line: continue
    sc, rest = line.split("|", 1)
    items.append((sc, rest))

# 4. 映射
ok = []; norace = []; nopet = []
for sc, name in items:
    # name 形如 "暗黑独角兽" 或 "暗黑独角兽 91730"
    mm = re.search(r'(\d+)\s*$', name)
    if not mm: continue
    iid = mm.group(1)
    pc = pet_map.get(iid)
    if not pc:
        nopet.append((sc, name, iid, None)); continue
    rm = re.search(r'(\d{5,6})$', pc)
    rid = rm.group(1) if rm else None
    if not rid or rid not in races:
        norace.append((sc, name, iid, pc, rid)); continue
    ok.append((sc, name, iid, pc, rid))

print(f"\n可安全切直发: {len(ok)}")
print(f"物品无 pet_cardid: {len(nopet)}")
print(f"种族在 Race.xml 不存在: {len(norace)}")

print("\n=== 不可切的明细(前40) ===")
for x in (nopet + norace)[:40]:
    print("  ", x)

# 导出可切清单
with open(r"D:\g22\_backup\lemon_partner_fix_20261205\ok_switch.tsv","w",encoding="utf-8",newline="") as f:
    for sc,name,iid,pc,rid in ok:
        f.write(f"{sc}\t{name}\t{iid}\t{rid}\n")
print("\n已导出 ok_switch.tsv")
