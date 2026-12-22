# -*- coding: utf-8 -*-
"""正式生成：把口哨分类图做成宠物卡风格卡面，写到 images\itemimg\whistlecard_*.png
同时生成 SQL 脚本：更新 product(type=8) 的 img。
规则：
  1) 20 件有同名真实宠物卡的 -> petcard_xxx.png
  2) 其余 -> whistlecard_<类别>.png（ride/farm/dog/cat/other/human/独立图）
"""
import os, re, shutil
from collections import Counter
from PIL import Image

D = r"D:\g22\_newshop\server\wwwroot\web\webshop\images\itemimg"
BLUE = (108, 108, 156)
IN0, IN1 = 15, 81
SCALE = 56
base = Image.open(os.path.join(D, 'petcard_10000004.png')).convert('RGB')

TSV = r"D:\g22\_audit\whistle_146_20261203.tsv"
PETLIST = r"D:\g22\_audit\petcard_list_20261203.tsv"
SQLOUT = r"D:\g22\_tools\_u_whistle_img_20261203.sql"

SUFFIX = ['召唤口哨', '召唤哨子', '的口哨', '口哨', '的哨子', '哨子', '召唤', '活动', '新手用']


def norm(n):
    s = n.strip()
    s = re.sub(r'\[[^\]]*\]|（[^）]*）|\([^)]*\)', '', s)
    s = re.sub(r'^\s*(宠物卡|伙伴卡|角色卡|宠物|伙伴)', '', s)
    s = s.replace(' ', '')
    changed = True
    while changed:
        changed = False
        for k in SUFFIX:
            if s.endswith(k) and len(s) > len(k):
                s = s[:-len(k)]; changed = True
        if s.startswith('活动'):
            s = s[2:]; changed = True
    return s.strip()


def silhouette(im):
    im = im.convert('RGB')
    w, h = im.size
    edge = [im.getpixel((x, 0)) for x in range(w)] + [im.getpixel((w - 1, y)) for y in range(h)]
    edge_avg = sum(sum(p) / 3 for p in edge) / len(edge)
    a, b = (IN0, IN1) if edge_avg < 200 else (0, min(w, h))
    crop = im.crop((a, a, b, b))
    px = crop.load()
    cw, ch = crop.size
    cnt = Counter(px[x, y] for y in range(ch) for x in range(cw))
    main = cnt.most_common(1)[0][0]
    ml = sum(main) / 3.0
    mask = Image.new('L', (cw, ch), 0)
    mp = mask.load()
    for y in range(ch):
        for x in range(cw):
            if abs(sum(px[x, y]) / 3.0 - ml) > 55:
                mp[x, y] = 255
    return mask, mask.getbbox()


def compose(im):
    mask, bbox = silhouette(im)
    out = base.copy()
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
    out.paste(Image.new('RGB', (nw, nh), (250, 250, 252)),
              (IN0 + (IN1 - IN0 - nw) // 2, IN0 + (IN1 - IN0 - nh) // 2), sub)
    return out


# 1. 生成类别卡面
cat_map = {
    'whistle_ride.png': 'whistlecard_ride.png',
    'whistle_farm.png': 'whistlecard_farm.png',
    'whistle_dog.png': 'whistlecard_dog.png',
    'whistle_cat.png': 'whistlecard_cat.png',
    'whistle_other.png': 'whistlecard_other.png',
}
for src, dst in cat_map.items():
    p = os.path.join(D, src)
    if os.path.exists(p):
        compose(Image.open(p)).save(os.path.join(D, dst), 'PNG')
        print('生成', dst)

# 人形类：直接用伙伴卡（本身即紫底白人形）
if os.path.exists(os.path.join(D, 'petcard_10000011.png')):
    shutil.copyfile(os.path.join(D, 'petcard_10000011.png'), os.path.join(D, 'whistlecard_human.png'))
    print('生成 whistlecard_human.png (复用伙伴卡)')

# 独立图（甜甜/蜜蜜/喵咪等）
for f in os.listdir(D):
    m = re.match(r'(whistle_1000\d+)\.png$', f)
    if m:
        compose(Image.open(os.path.join(D, f))).save(os.path.join(D, 'whistlecard_%s.png' % m.group(1)), 'PNG')
        print('生成 whistlecard_%s.png' % m.group(1))

# 2. 真实宠物卡映射
petn = {}
for line in open(PETLIST, encoding='utf-8', errors='ignore'):
    p = line.rstrip('\n').split('~')
    if len(p) >= 3 and p[0].strip().isdigit():
        petn[norm(p[1])] = p[2].strip()

lines, hit, cat = [], 0, 0
for line in open(TSV, encoding='utf-8', errors='ignore'):
    p = line.rstrip('\n').split('~')
    if len(p) < 4 or not p[0].strip().isdigit():
        continue
    code, cls, name, old = p[0].strip(), p[1].strip(), p[2].strip(), p[3].strip()
    target = None
    real = petn.get(norm(name))
    if real and real.startswith('petcard_'):
        target = real; hit += 1
    else:
        m = re.match(r'(whistle_\d+)\.png$', old)
        if m:
            target = 'whistlecard_%s.png' % m.group(1)
        else:
            m2 = re.match(r'whistle_([a-z]+)\.png$', old)
            target = 'whistlecard_%s.png' % (m2.group(1) if m2 else 'other')
        cat += 1
    lines.append("UPDATE product SET img='%s' WHERE salecode=%s AND type=8;" % (target, code))

open(SQLOUT, 'w', encoding='utf-8-sig').write('\n'.join(lines) + '\n')
print('SQL', SQLOUT, '总', len(lines), '真实卡', hit, '类别卡', cat)
