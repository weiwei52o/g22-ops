# -*- coding: utf-8 -*-
"""按昨天(_gen_official_cards.py)的做法重做商城宠物卡：
   classid -> PetRaceDesc.Card_Icon -> 客户端官方卡图 dds -> 白底 96x96 PNG
   伙伴类(7302xx)在 PetRaceDesc 里指向不存在的 gui_miniportrait_card_partner_*，改用手工映射到 data\material\etc\pet_card。
用法: python _gen_petcard_20261202.py [--dry] [--preview]
"""
import os, re, sys
from PIL import Image

DRY     = '--dry' in sys.argv
PREVIEW = '--preview' in sys.argv
DESC = r"D:\g22\_tools\_extract\petracedesc.xml"
SRC  = r"D:\MabinogiPotato\data\gfx\image"
MAT  = r"D:\MabinogiPotato\data\material\etc\pet_card"
DST  = r"D:\g22\_newshop\server\wwwroot\web\webshop\images\itemimg"
MAP  = r"D:\g22\_tools\_q_cls2.txt"
TSV  = r"D:\g22\_audit\petcard_商品名_20261202.tsv"

PARTNER = {
    '730204': 'partner_card_female.dds',
    '730205': 'partner_card_male.dds',
    '730206': 'partner_card_female.dds',
    '730207': 'partner_card_female.dds',
    '730208': 'partner_card_william.dds',
    '730209': 'partner_card_rz_remram.dds',
    '730210': 'partner_card_rz_remram.dds',
}

txt = open(DESC, 'rb').read().decode('utf-16')
pets = {}
for m in re.finditer(r'<Pet\s+([^>]*?)/>', txt, re.S):
    a = dict(re.findall(r'(\w+)\s*=\s*"([^"]*)"', m.group(1)))
    pid = a.get('ID', ''); ci = (a.get('Card_Icon', '') or '').strip()
    if pid and ci:
        pets[pid] = ci

want = set()
for line in open(TSV, encoding='utf-8-sig'):
    p = line.rstrip('\n').split('\t')
    if p and p[0].strip().isdigit():
        want.add(p[0].strip())

rows = []
for line in open(MAP, encoding='gbk', errors='ignore'):
    p = line.rstrip('\n').split('|')
    if len(p) == 4 and p[0] in want:
        rows.append(p)

files = {f.lower(): f for f in os.listdir(SRC)}
mset  = {f.lower(): f for f in os.listdir(MAT)}

def resolve(cls):
    """返回 (绝对路径, 源文件名) 或 (None, 期望名)"""
    if cls in PARTNER:
        f = PARTNER[cls]
        return (os.path.join(MAT, mset[f]), f) if f in mset else (None, f)
    ci = pets.get(cls, '').strip()
    fn = os.path.basename(ci).lower() if ci else ''
    if fn and fn in files:
        return os.path.join(SRC, files[fn]), files[fn]
    return None, fn or '(无Card_Icon)'

BLUE = (105, 108, 148)   # 官方蓝紫卡底色（取自 petcard_10000001 主色）

def partner_card(path):
    """伙伴卡原图是 128x256 的灰白占位人形，转成与宠物卡一致的“蓝紫底+白剪影”方卡"""
    im = Image.open(path).convert('RGBA')
    bg = Image.new('RGB', im.size, (255, 255, 255))
    bg.paste(im, mask=im.split()[3])
    px = bg.load()
    w, h = bg.size
    out = Image.new('RGB', (w, h))
    po = out.load()
    xs, ys = [], []
    for y in range(h):
        for x in range(w):
            r, g, b = px[x, y]
            a = (255 - (r + g + b) / 3.0) / 74.0
            a = 0.0 if a < 0.08 else (1.0 if a > 1 else a)
            po[x, y] = tuple(int(BLUE[i] * (1 - a) + 255 * a) for i in range(3))
            if a > 0.2:
                xs.append(x); ys.append(y)
    if xs:
        x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
        side = max(x1 - x0, y1 - y0) + 16
        cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
        box = (max(0, cx - side // 2), max(0, cy - side // 2),
               min(w, cx + side // 2), min(h, cy + side // 2))
        out = out.crop(box)
    return out.resize((96, 96), Image.NEAREST)

done, skip, tiles = [], [], []
for code, name, cls, _img in rows:
    path, fn = resolve(cls)
    if not path:
        skip.append((code, name, cls, fn)); continue
    if cls in PARTNER:
        card = partner_card(path)
    else:
        im = Image.open(path).convert('RGBA')
        bg = Image.new('RGB', im.size, (255, 255, 255))
        bg.paste(im, mask=im.split()[3])
        card = bg.resize((96, 96), Image.LANCZOS)
    done.append((code, name, cls, fn, card))
    if not DRY:
        card.save(os.path.join(DST, 'petcard_%s.png' % code), 'PNG')

print('目标商品', len(want), '本次处理', len(rows), '命中', len(done), '缺图', len(skip))
for s in skip:
    print('SKIP', s)

if PREVIEW and done:
    pick, seen = [], set()
    for item in done:                      # 每个类别取第一张，最多 24 张
        if item[2] in seen: continue
        seen.add(item[2]); pick.append(item)
        if len(pick) >= 30: break
    cols, cell, pad = 6, 96, 8
    rowsn = (len(pick) + cols - 1) // cols
    sheet = Image.new('RGB', (cols * (cell + pad) + pad, rowsn * (cell + pad) + pad), (32, 32, 40))
    for i, it in enumerate(pick):
        x = pad + (i % cols) * (cell + pad); y = pad + (i // cols) * (cell + pad)
        sheet.paste(it[4], (x, y))
    out = r"D:\g22\_audit\商城宠物卡预览_官方卡_20261202.png"
    sheet.save(out, 'PNG')
    print('预览已生成', out)
    print('预览清单:', ' | '.join('%s:%s' % (it[0], it[1]) for it in pick))

