# -*- coding: utf-8 -*-
"""把 6 张宠物表统一裁到前 N 个宠物（默认 355），保证表间一致、无孤儿条目"""
import os, re, sys, shutil

D = r'D:\g22\_extract_g22srv_full\server\LoginServer64\data\db\Pet'
N = int(sys.argv[1]) if len(sys.argv) > 1 else 355

def read(f):
    raw = open(os.path.join(D, f), 'rb').read()
    bom = raw[:2] == b'\xff\xfe'
    return (raw[2:].decode('utf-16-le') if bom else raw.decode('utf-8')), bom

def write(f, t, bom):
    data = (b'\xff\xfe' if bom else b'') + t.encode('utf-16-le' if bom else 'utf-8')
    open(os.path.join(D, f), 'wb').write(data)

# 先还原所有原始表
for f, bak in (('PetRaceDesc.xml', 'PetRaceDesc.xml.fullbak'),
               ('PetColorSet.xml', 'PetColorSet.xml.bak_color'),
               ('PetSkillTable.xml', 'PetSkillTable.xml.bak_skill'),
               ('PetGenerationTable.xml', 'PetGenerationTable.xml.bak_gen'),
               ('PetRebirthTable.xml', 'PetRebirthTable.xml.bak_rebirth'),
               ('PetAgeTable.xml', 'PetAgeTable.xml.orig')):
    src, dst = os.path.join(D, bak), os.path.join(D, f)
    if os.path.exists(src) and os.path.exists(dst):
        shutil.copyfile(src, dst)

# 取前 N 个 ID
t, bom = read('PetRaceDesc.xml')
ents = re.findall(r'<Pet [^>]*/>', t)
keep = [re.search(r'ID = "(\d+)"', e).group(1) for e in ents[:N]]
keepset = set(keep)
print('保留', len(keep), '个宠物 ID')

# 1)种表
t, bom = read('PetRaceDesc.xml')
head, body = t.split('<PetRaceDesc>', 1)
tail = body[body.rfind('</PetRaceDesc>'):]
write('PetRaceDesc.xml', head + '<PetRaceDesc>\r\n' + '\r\n'.join(ents[:N]) + '\r\n' + tail, bom)

# 2) PetAgeTable：按 <Pet ID="x"> ... </Pet> 块裁剪
t, bom = read('PetAgeTable.xml')
def filter_blocks(text, open_re, id_re):
    out, pos = [], 0
    for m in re.finditer(open_re, text):
        i = m.start()
        j = text.find('</Pet>', i) + len('</Pet>')
        pid = re.search(id_re, text[i:j]).group(1)
        out.append((i, j, pid))
    # 拼接：保留头部 + 命中块 + 中间非块文本 + 尾部
    res, last = [], 0
    for i, j, pid in out:
        res.append(text[last:i])
        if pid in keepset:
            res.append(text[i:j])
        last = j
    res.append(text[last:])
    return ''.join(res)
t2 = filter_blocks(t, r'<Pet\s+(?:ID|id)\s*=\s*"(\d+)"', r'(?:ID|id)\s*=\s*"(\d+)"')
write('PetAgeTable.xml', t2, bom)
print('PetAgeTable', len(t), '->', len(t2))

# 3) PetColorSet（无缩进版本也已兼容）
t, bom = read('PetColorSet.xml')
t2 = filter_blocks(t, r'<Pet\s+(?:ID|id)\s*=\s*"(\d+)"', r'(?:ID|id)\s*=\s*"(\d+)"')
write('PetColorSet.xml', t2, bom)
print('PetColorSet', len(t), '->', len(t2))

# 4) PetSkillTable
t, bom = read('PetSkillTable.xml')
t2 = filter_blocks(t, r'<Pet\s+(?:ID|id)\s*=\s*"(\d+)"', r'(?:ID|id)\s*=\s*"(\d+)"')
write('PetSkillTable.xml', t2, bom)
print('PetSkillTable', len(t), '->', len(t2))

# 5) PetGenerationTable：按 <Generation Pet_ID = "x" .../> 行裁剪
t, bom = read('PetGenerationTable.xml')
lines = t.splitlines(True)
kept = []
for ln in lines:
    m = re.search(r'<Generation\s+Pet_ID\s*=\s*"(\d+)"', ln)
    if m and m.group(1) not in keepset:
        continue
    kept.append(ln)
write('PetGenerationTable.xml', ''.join(kept), bom)
print('PetGenerationTable 行数', len(lines), '->', len(kept))

# 6) PetRebirthTable：按 <Card ID="x"> ... </Card> 块裁剪
t, bom = read('PetRebirthTable.xml')
res, last = [], 0
for m in re.finditer(r'<Card\s+ID\s*=\s*"(\d+)"', t):
    i = m.start()
    j = t.find('</Card>', i) + len('</Card>')
    pid = m.group(1)
    res.append(t[last:i])
    if pid in keepset:
        res.append(t[i:j])
    last = j
res.append(t[last:])
t2 = ''.join(res)
write('PetRebirthTable.xml', t2, bom)
print('PetRebirthTable', len(t), '->', len(t2))
print('完成')
