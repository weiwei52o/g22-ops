# -*- coding: utf-8 -*-
"""口哨分类图标 -> 宠物卡风格：借用宠物卡底板(外框+花边)，内部换成紫底 + 白剪影。
输出预览，不覆盖原文件。
"""
import os
from collections import Counter
from PIL import Image

D = r"D:\g22\_newshop\server\wwwroot\web\webshop\images\itemimg"
OUT = r"D:\g22\_audit\口哨卡面_统一风_20261203.png"
FILES = ['whistle_ride.png', 'whistle_farm.png', 'whistle_dog.png',
         'whistle_cat.png', 'whistle_human.png', 'whistle_other.png',
         'whistle_100001361.png', 'whistle_100001362.png']
BLUE = (108, 108, 156)
IN0, IN1 = 15, 81          # 宠物卡内部区域
SCALE = 56                 # 剪影目标高度

base = Image.open(os.path.join(D, 'petcard_10000004.png')).convert('RGB')


def silhouette(im):
    """从 whistle 图取出剪影 mask（True=剪影）"""
    im = im.convert('RGB')
    w, h = im.size
    # 判断是否带外框：最外圈平均亮度偏暗
    edge = [im.getpixel((x, 0)) for x in range(w)] + [im.getpixel((w - 1, y)) for y in range(h)]
    edge_avg = sum(sum(p) / 3 for p in edge) / len(edge)
    box = (IN0, IN1) if edge_avg < 200 else (0, min(w, h))
    a, b = box
    crop = im.crop((a, a, b, b))
    px = crop.load()
    cw, ch = crop.size
    # 主色
    cnt = Counter(px[x, y] for y in range(ch) for x in range(cw))
    main = cnt.most_common(1)[0][0]
    ml = sum(main) / 3.0
    mask = Image.new('L', (cw, ch), 0)
    mp = mask.load()
    for y in range(ch):
        for x in range(cw):
            l = sum(px[x, y]) / 3.0
            if abs(l - ml) > 55:
                mp[x, y] = 255
    bbox = mask.getbbox()
    return mask, bbox


def compose(im):
    mask, bbox = silhouette(im)
    out = base.copy()
    # 内部刷紫
    out.paste(Image.new('RGB', (IN1 - IN0, IN1 - IN0), BLUE), (IN0, IN0))
    if not bbox:
        return out
    sub = mask.crop(bbox)
    w, h = sub.size
    k = SCALE / float(h)
    nw, nh = max(1, int(round(w * k))), SCALE
    if nw > IN1 - IN0 - 10:
        k2 = (IN1 - IN0 - 10) / float(w)
        nw, nh = IN1 - IN0 - 10, max(1, int(round(h * k2)))
    sub = sub.resize((nw, nh), Image.LANCZOS)
    x = IN0 + (IN1 - IN0 - nw) // 2
    y = IN0 + (IN1 - IN0 - nh) // 2
    white = Image.new('RGB', (nw, nh), (250, 250, 252))
    out.paste(white, (x, y), sub)
    return out


items = [('ref', base)]
for f in FILES:
    p = os.path.join(D, f)
    if os.path.exists(p):
        items.append((f, compose(Image.open(p))))

cols, cell, pad = 5, 96, 8
rows = (len(items) + cols - 1) // cols
sheet = Image.new('RGB', (cols * (cell + pad) + pad, rows * (cell + pad) + pad), (40, 40, 48))
for i, (n, im) in enumerate(items):
    sheet.paste(im, (pad + (i % cols) * (cell + pad), pad + (i // cols) * (cell + pad)))
sheet = sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST)
sheet.save(OUT, 'PNG')
print('预览', OUT)
print('顺序', [i[0] for i in items])
