import os, re
sdir = r"D:\g22\_newshop\server\GameServer64_ch1\data\script\Event\Item"
placeholder = []
keys = {}
total = 0
for f in os.listdir(sdir):
    if not f.lower().endswith('.mint'): continue
    total += 1
    p = os.path.join(sdir, f)
    b = open(p,'rb').read()
    if b[:2] == b'\xff\xfe': s = b[2:].decode('utf-16-le', 'replace')
    elif b[:3] == b'\xef\xbb\xbf': s = b[3:].decode('utf-8','replace')
    else: s = b.decode('utf-8','replace')
    body = re.sub(r'//[^\n]*', '', s)
    calls = re.findall(r'ShowMessageView\(\s*\[?\s*"([^"]+)"', body)
    stmts = len(re.findall(r';', body))
    # 只有一条消息、无其它语句、无 AddItem 等
    if calls and stmts <= 2 and 'AddItem' not in body and 'GiveItem' not in body:
        placeholder.append((f, calls[0]))
    for k in calls:
        keys.setdefault(k, 0)
        keys[k]+=1

print("mint 总数:", total)
print("纯占位（只弹一条文本）:", len(placeholder))
for f,k in placeholder[:30]:
    print("  ", f, "->", k)
