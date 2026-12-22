# -*- coding: utf-8 -*-
"""口哨分类图 -> 宠物卡风格（紫底 + 白剪影），只改内部区域，保留原外框。
输出预览，不覆盖原文件。
"""
import os
from PIL import Image

D = r"D:\g22\_newshop\server\wwwroot\web\webshop\images\itemimg"
OUT = r"D:\g22\_audit\口哨卡面预览_20261203.png"
FILES = ['whistle_ride.png', 'whistle_farm.png', 'whistle_dog.png',
         'whistle_cat.png', 'whistle_human.png', 'whistle_other.png',
         'whistle_100001361.png', 'whistle_100001362.png']
BLUE = (108, 108, 156)
INNER = (15, 81)          # 内部区域起止（含头不含尾）


def convert(im):
    im = im.convert('RGBA')
    w, h = im.size
    out = im.copy()
    po = out.load()
    a0, a1 = INNER
    for y in range(a0, min(a1, h)):
        for x in range(a0, min(a1, w)):
            r, g, b, al = po[x, y]
            if al == 0:
                continue
            avg = (r + g + b) / 3.0
            k = (255.0 - avg) / 148.0
            k = 0.0 if k < 0.05 else (1.0 if k > 1 else k)
            po[x, y] = (int(BLUE[0] * (1 - k) + 255 * k),
                        int(BLUE[1] * (1 - k) + 255 * k),
                        int(BLUE[2] * (1 - k) + 255 * k), al)
    return out


cards = []
for f in FILES:
    p = os.path.join(D, f)
    if os.path.exists(p):
        cards.append((f, convert(Image.open(p))))

ref = Image.open(os.path.join(D, 'petcard_10000004.png')).convert('RGBA')
cols, cell, pad = 5, 96, 8
rows = (len(cards) + 1 + cols - 1) // cols
sheet = Image.new('RGB', (cols * (cell + pad) + pad, rows * (cell + pad) + pad), (40, 40, 48))
items = [('ref', ref)] + cards
for i, (n, im) in enumerate(items):
    x = pad + (i % cols) * (cell + pad)
    y = pad + (i // cols) * (cell + pad)
    sheet.paste(im.convert('RGB'), (x, y))
sheet = sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST)
sheet.save(OUT, 'PNG')
print('预览', OUT, items and [i[0] for i in items])
