# -*- coding: utf-8 -*-
"""补 5 个缺失的重生图标 + 给本地 Race.china.txt 补 12331 名字行。
来源图标全部取自「同格位/同卡图」的兄弟宠物，保证与数据语义一致。"""
import os, re, shutil, hashlib

LOC = r'D:\MabinogiPotato\data\gfx\gui\pet'
BAK = r'D:\g22\_tools\_petrebirth_backup\v1223_add5icons_20261201'
NAME = r'D:\MabinogiPotato\data\local\xml\Race.china.txt'

# 目标ID -> 源ID（同格位/同卡图的兄弟宠物）
PAIRS = {
    '490398': '490042',   # 徒安的魂·闪耀星辰途安 ← 徒安的魂（卡图同为 490042）
    '490393': '490108',   # 妖精芙萝拉 ← 同格位 1565、同卡图 270903
    '500008': '490264',   # 复古波比 ← 同格位 1653、同卡图 271401
    '490397': '490117',   # 龙 ← 同格位 1573、同卡图 pet_dragon
    '491005': '490305',   # 筋斗云莓果棉花糖 ← 同格位 1460 同名宠物
}

os.makedirs(BAK, exist_ok=True)
for dst_id, src_id in PAIRS.items():
    src = os.path.join(LOC, 'pet_rebirth_icon_%s.dds' % src_id)
    dst = os.path.join(LOC, 'pet_rebirth_icon_%s.dds' % dst_id)
    if not os.path.exists(src):
        raise SystemExit('源缺失: ' + src)
    if os.path.exists(dst):
        shutil.copy2(dst, os.path.join(BAK, os.path.basename(dst)))
    shutil.copy2(src, dst)
    print('生成 %s (%d B) ← %s' % (os.path.basename(dst), os.path.getsize(dst), os.path.basename(src)))

# ---- 名字表补 12331 ----
shutil.copy2(NAME, os.path.join(BAK, 'Race.china.txt'))
raw = open(NAME, 'rb').read()
assert raw[:2] == b'\xff\xfe', '不是 UTF-16LE BOM'
text = raw.decode('utf-16')
crlf = '\r\n' in text
lines = text.split('\r\n')
if lines and lines[-1] == '':
    lines = lines[:-1]
if any(l.split('\t')[0].strip() == '12331' for l in lines):
    print('名字表已存在 12331，跳过')
else:
    idx = len(lines)
    for i, l in enumerate(lines):
        head = l.split('\t')[0].strip()
        if head.isdigit() and int(head) > 12331:
            idx = i
            break
    lines.insert(idx, '12331\t闪耀星辰途安')
    out = '\r\n'.join(lines) + ('\r\n' if crlf else '')
    open(NAME, 'wb').write(out.encode('utf-16'))
    print('名字表插入 12331 -> 行数 %d，位置 %d' % (len(lines), idx + 1))

# 校验
raw2 = open(NAME, 'rb').read()
t2 = raw2.decode('utf-16')
hit = [l for l in t2.split('\r\n') if l.split('\t')[0].strip() == '12331']
print('校验：大小 %d B，行数 %d，12331 行 = %s' % (len(raw2), len(t2.split('\r\n')) - 1, hit))
