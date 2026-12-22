import os, re, xml.etree.ElementTree as ET

root = r'D:\g22\_newshop\server\GameServer64_ch1\data'
bad = []
badc = []
for dirpath, _, files in os.walk(root):
    for fn in files:
        if not fn.lower().endswith('.xml'):
            continue
        p = os.path.join(dirpath, fn)
        try:
            raw = open(p, 'rb').read()
        except Exception as e:
            continue
        txt = None
        for enc in ('utf-8-sig', 'utf-16', 'cp949'):
            try:
                txt = raw.decode(enc)
                break
            except Exception:
                continue
        if txt is None:
            bad.append((p, 'decode fail'))
            continue
        if re.search(r'<!-{3,}', txt) or re.search(r'-{3,}>', txt):
            badc.append(p)
        try:
            ET.fromstring(txt.encode('utf-8'))
        except Exception as e:
            msg = str(e)
            if 'encoding' in msg.lower():
                continue
            bad.append((p, msg[:90]))
print('=== 非法注释文件 ===', len(badc))
for p in badc: print('  ', p.replace(root, ''))
print('=== 严格解析失败文件 ===', len(bad))
for p, m in bad: print('  ', p.replace(root, ''), '|', m)