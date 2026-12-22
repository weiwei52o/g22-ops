# -*- coding: utf-8 -*-
"""把口哨商品(type=8)的卡面从 6 张分类示意图换成官方宠物卡图（与宠物卡片同一风格）。
   classid -> PetRaceDesc.Card_Icon -> 客户端 dds -> 96x96 PNG
输出: images\itemimg\petcard_<salecode>.png
用法: python _gen_whistle_petcard_20261203.py [--dry] [--preview]
"""
import os, re, sys
from PIL import Image

DRY     = '--dry' in sys.argv
PREVIEW = '--preview' in sys.argv
DESC = r"D:\g22\_tools\_extract\petracedesc.xml"
SRC  = r"D:\MabinogiPotato\data\gfx\image"
MAT  = r"D:\MabinogiPotato\data\material\etc\pet_card"
DST  = r"D:\g22\_newshop\server\wwwroot\web\webshop\images\itemimg"
TSV  = r"D:\g22\_audit\whistle_146_20261203.tsv"

txt = open(DESC, 'rb').read().decode('utf-16')
pets = {}
for m in re.finditer(r'<Pet\s+([^>]*?)/>', txt, re.S):
    a = dict(re.findall(r'(\w+)\s*=\s*"([^"]*)"', m.group(1)))
    pid = a.get('ID', ''); ci = (a.get('Card_Icon', '') or '').strip()
    if pid and ci:
        pets[pid] = ci

files = {f.lower(): f for f in os.listdir(SRC)}
mset  = {f.lower(): f for f in os.listdir(MAT)}

rows = []
for line in open(TSV, encoding='utf-8', errors='ignore'):
    p = line.rstrip('\n').split('~')
    if len(p) >= 4 and p[0].strip().isdigit():
        rows.append((p[0].strip(), p[1].strip(), p[2].strip(), p[3].strip()))

def resolve(cls):
    ci = pets.get(cls, '').strip()
    fn = os.path.basename(ci).lower() if ci else ''
    if fn and fn in files:
        return os.path.join(SRC, files[fn]), files[fn]
    if fn and fn in mset:
        return os.path.join(MAT, mset[fn]), 'material:' + mset[fn]
    return None, fn or '(无Card_Icon)'

done, skip = [], []
for code, cls, name, oldimg in rows:
    path, fn = resolve(cls)
    if not path:
        skip.append((code, name, cls, fn)); continue
    im = Image.open(path).convert('RGBA')
    bg = Image.new('RGB', im.size, (255, 255, 255))
    bg.paste(im, mask=im.split()[3])
    card = bg.resize((96, 96), Image.LANCZOS)
    done.append((code, name, cls, fn, card))
    if not DRY:
        card.save(os.path.join(DST, 'petcard_%s.png' % code), 'PNG')

print('清单', len(rows), '命中', len(done), '缺图', len(skip))
for s in skip:
    print('SKIP', s)

if PREVIEW and done:
    pick, seen = [], set()
    for it in done:
        if it[2] in seen: continue
        seen.add(it[2]); pick.append(it)
        if len(pick) >= 30: break
    cols, cell, pad = 6, 96, 8
    rowsn = (len(pick) + cols - 1) // cols
    sheet = Image.new('RGB', (cols * (cell + pad) + pad, rowsn * (cell + pad) + pad), (32, 32, 40))
    for i, it in enumerate(pick):
        sheet.paste(it[4], (pad + (i % cols) * (cell + pad), pad + (i // cols) * (cell + pad)))
    out = r"D:\g22\_audit\口哨卡面预览_20261203.png"
    sheet.save(out, 'PNG')
    print('预览', out)
