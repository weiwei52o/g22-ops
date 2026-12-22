# -*- coding: utf-8 -*-
"""
技能修炼速度整表缩放到指定倍率（复刻 G20 §108.32 的 0.3 倍手法）

规则：
  1) 值  = 原值 × RATE（保留 4 位小数，最小 0.0001）
  2) 次数 = 原次数 ÷ RATE 向上取整，并保证 新值 × 新次数 ≥ 原值 × 原次数（可修上限绝不下降）
  3) 次数撞 32767 上限时：次数顶格 32767，值由 原总量 / 32767 向上取到 4 位小数
  4) 文本、分隔符、畸形写法一律原样保留，只动 add() 前两个数字

用法：
  python apply_skill_rate.py 0.3          # 试算，只打印统计与抽样
  python apply_skill_rate.py 0.3 apply    # 落盘（先自动生成 .bak）
"""
import re, sys, math, shutil, os

RATE = float(sys.argv[1]) if len(sys.argv) > 1 else 0.3
APPLY = len(sys.argv) > 2 and sys.argv[2].lower() == 'apply'

FILES = [
    r'D:\g22\_newshop\server\GameServer64_ch1\data\local\xml\SkillLevelDescription.china.txt',
    r'D:\g22\_newshop\server\GameServer64_house\data\local\xml\SkillLevelDescription.china.txt',
    r'D:\g22\_newshop\server\NpcClient_ch1\data\local\xml\SkillLevelDescription.china.txt',
    r'D:\g22\_newshop\server\NpcClient_house\data\local\xml\SkillLevelDescription.china.txt',
]

# 2026-12-06 修复：原正则要求第三个参数以引号开头、且逗号紧贴数字，
# 导致「无引号描述」和「数字后有空格再逗号」的两类行（共 1152 行、约 12% 分数）被漏改。
# 新正则只锚定 add( 前两个数字，不关心后面的描述格式。
PAT = re.compile(r'add\(\s*([0-9]+(?:\.[0-9]+)?)\s*,\s*([0-9]+)\s*,')


def fmt(v):
    s = f'{v:.4f}'.rstrip('0').rstrip('.')
    return s if s else '0'


def make_repl(stats):
    def repl(m):
        ov = float(m.group(1))
        on = int(m.group(2))
        total = ov * on
        nv = round(ov * RATE, 4)
        if nv < 0.0001:
            nv = 0.0001
        nn = math.ceil(on / RATE)
        need = math.ceil(total / nv - 1e-9)
        if need > nn:
            nn = need
        if nn > 32767:
            nn = 32767
            nv = math.ceil(total / nn * 10000) / 10000
        # 校验：上限不降
        if nv * nn + 1e-9 < total:
            nn = math.ceil(total / nv - 1e-9)
        stats['n'] += 1
        stats['before_total'] += total
        stats['after_total'] += nv * nn
        if nn >= 32767:
            stats['cap'] += 1
        if nv * nn + 1e-9 < total:
            stats['bad'] += 1
        return f'add({fmt(nv)}, {nn},'
    return repl


for f in FILES:
    if not os.path.exists(f):
        print(f'[跳过] 不存在: {f}')
        continue
    with open(f, 'r', encoding='utf-16') as fp:
        text = fp.read()
    stats = {'n': 0, 'before_total': 0.0, 'after_total': 0.0, 'cap': 0, 'bad': 0}
    new = PAT.sub(make_repl(stats), text)
    ratio = (stats['after_total'] / stats['before_total'] * 100) if stats['before_total'] else 0
    print(f'--- {os.path.basename(os.path.dirname(os.path.dirname(os.path.dirname(f))))} '
          f'{os.path.getsize(f)}B')
    print(f'    add()条数={stats["n"]}  顶格32767={stats["cap"]}  上限不达标={stats["bad"]}')
    print(f'    总量 {stats["before_total"]:.1f} -> {stats["after_total"]:.1f} ({ratio:.3f}%)')
    if stats['n']:
        # 抽样
        samples = PAT.findall(text)[:3]
        new_samples = PAT.findall(new)[:3]
        for a, b in zip(samples, new_samples):
            print(f'    抽样 add({a[0]}, {a[1]}, ..) -> add({b[0]}, {b[1]}, ..)')
    if APPLY:
        bak = f + '.bak_1x'
        if not os.path.exists(bak):
            shutil.copy2(f, bak)
        with open(f, 'w', encoding='utf-16') as fp:
            fp.write(new)
        print(f'    [已落盘] 备份: {bak}')
