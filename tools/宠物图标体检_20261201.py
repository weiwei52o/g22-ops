# -*- coding: utf-8 -*-
"""宠物创建界面图标体检：
1) 从 gfx1_SQ.pack 抽出全部原厂 pet_rebirth_icon_*.dds
2) 与客户端 data 目录逐个比对 sha256，标出「原厂原样 / 本地改过 / 本地新增」
3) 结合服务端 PetRaceDesc，按 position_index（就是界面格子）汇总
4) 输出 CSV；控制台只打汇总
"""
import os, re, sys, csv, hashlib, shutil
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
from mabipack import Pack

CLIENT = r'D:\MabinogiPotato'
PACK = os.path.join(CLIENT, r'package\gfx1_SQ.pack')
LOCAL_DIR = os.path.join(CLIENT, r'data\gfx\gui\pet')
ORIG_DIR = r'D:\g22\_tools\_pet_icons_orig_20261201'
PETDESC = r'D:\g22\server_yd\server\LoginServer64\data\db\Pet\PetRaceDesc.xml'
OUT_CSV = r'D:\g22\_tools\宠物图标体检_20261201.csv'


def sha(path):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for b in iter(lambda: f.read(1 << 20), b''):
            h.update(b)
    return h.hexdigest()


def main():
    # 1. 抽原厂图标
    os.makedirs(ORIG_DIR, exist_ok=True)
    p = Pack(PACK)
    orig_ids = {}
    for e in p.entries:
        m = re.search(r'pet_rebirth_icon_(\d+)\.dds$', e.path)
        if not m:
            continue
        pid = m.group(1)
        out = os.path.join(ORIG_DIR, 'pet_rebirth_icon_%s.dds' % pid)
        if not os.path.exists(out):
            data = p.data(e)
            with open(out, 'wb') as f:
                f.write(data)
        orig_ids[pid] = os.path.join(ORIG_DIR, 'pet_rebirth_icon_%s.dds' % pid)
    p.close()
    print('包内原厂图标: %d 张，已导出到 %s' % (len(orig_ids), ORIG_DIR))

    # 2. 本地目录索引
    local = {}
    for fn in os.listdir(LOCAL_DIR):
        m = re.search(r'pet_rebirth_icon_(\d+)\.dds$', fn)
        if m:
            local[m.group(1)] = os.path.join(LOCAL_DIR, fn)
    print('本地图标: %d 个' % len(local))

    orig_sha = {pid: sha(pth) for pid, pth in orig_ids.items()}
    local_sha = {pid: sha(pth) for pid, pth in local.items()}

    same = [pid for pid in orig_ids if pid in local_sha and local_sha[pid] == orig_sha[pid]]
    changed = [pid for pid in orig_ids if pid in local_sha and local_sha[pid] != orig_sha[pid]]
    missing_local = [pid for pid in orig_ids if pid not in local_sha]
    extra = [pid for pid in local_sha if pid not in orig_sha]
    print('原厂原样 %d / 本地改过 %d / 原厂有但本地缺 %d / 本地新增 %d'
          % (len(same), len(changed), len(missing_local), len(extra)))

    # 3. 服务端宠物表
    txt = open(PETDESC, 'rb').read().decode('utf-16-le', 'ignore')
    rows = [dict(re.findall(r'(\w+)\s*=\s*"([^"]*)"', r)) for r in re.findall(r'<Pet\b[^>]*>', txt)]
    print('服务端宠物条目: %d' % len(rows))

    def is_shell(r):
        return (r.get('Type_shape', '') == '0'
                and not r.get('Card_Icon', '').strip()
                and r.get('IsPetQuestEnable', '').lower() in ('false', '0', '')
                and r.get('IsPetHouseEnable', '').lower() in ('false', '0', ''))

    slots = {}
    for r in rows:
        slots.setdefault(r.get('position_index', '?'), []).append(r)

    # 4. 汇总
    stat = dict(slots=len(slots), slots_blank=0, shells=0, no_icon=0, ok=0)
    out = []
    for pos in sorted(slots, key=lambda x: int(x) if x.isdigit() else 0):
        rs = slots[pos]
        ids = [r['ID'] for r in rs]
        shells = [r for r in rs if is_shell(r)]
        real = [r for r in rs if not is_shell(r)]
        have_icon = [i for i in ids if i in local_sha or i in orig_sha]
        orig_ok = [i for i in ids if i in local_sha and i in orig_sha and local_sha[i] == orig_sha[i]]
        stat['shells'] += len(shells)
        if not real:
            stat['slots_blank'] += 1
            kind = '全是空壳'
        elif not have_icon:
            kind = '真宠但无图标'
        elif not orig_ok:
            kind = '有图标(非原厂)'
        else:
            kind = '正常'
        if kind == '正常':
            stat['ok'] += 1
        elif kind == '真宠但无图标':
            stat['no_icon'] += 1
        out.append({
            'position_index': pos,
            '格内宠物ID': ' '.join(ids),
            '条目数': len(rs),
            '空壳数': len(shells),
            '有图标数': len(have_icon),
            '原厂图标数': len(orig_ok),
            '判定': kind,
            '模型': (real or rs)[0].get('Card_Mesh', ''),
            '说明(h깨)': (real or rs)[0].get('Init_Desc', '')[:40],
        })

    os.makedirs(os.path.dirname(OUT_CSV), exist_ok=True)
    with open(OUT_CSV, 'w', newline='', encoding='utf-8-sig') as f:
        w = csv.DictWriter(f, fieldnames=list(out[0].keys()))
        w.writeheader()
        w.writerows(out)

    print('界面格子(去重 position_index): %d' % stat['slots'])
    print('  其中整格全是空壳: %d 格' % stat['slots_blank'])
    print('  真宠但一个图标都没有: %d 格' % stat['no_icon'])
    print('  图标非原厂(我们改过/自造): %d 格' % sum(1 for o in out if o['判定'] == '有图标(非原厂)'))
    print('  正常(原厂图标对得上): %d 格' % stat['ok'])
    print('空壳条目总数: %d 条' % stat['shells'])
    print('明细 CSV: %s' % OUT_CSV)


if __name__ == '__main__':
    main()
