# -*- coding: utf-8 -*-
from PIL import Image
D = r"D:\g22\_newshop\server\wwwroot\web\webshop\images\itemimg"
for f in ['petcard_10000004.png', 'whistle_ride.png', 'whistle_cat.png', 'petcard_10000088.png']:
    im = Image.open(D + '\\' + f).convert('RGBA')
    print('==', f, im.size, im.mode)
    w, h = im.size
    if w == h:
        # 打印中线行/列的颜色变化点
        for label, pts in (('row', [(x, h // 2) for x in range(w)]), ('col', [(w // 2, y) for y in range(h)])):
            prev = None; runs = []
            for i, (x, y) in enumerate(pts):
                c = im.getpixel((x, y))[:3]
                q = tuple(v // 24 * 24 for v in c)
                if q != prev:
                    runs.append((i, c)); prev = q
            print('  ', label, runs[:16])
