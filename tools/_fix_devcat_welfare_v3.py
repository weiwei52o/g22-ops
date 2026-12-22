import os, time

ROOT = r'D:\g22\_newshop\server'
TARGETS = [
    r'GameServer64_ch1\data\script\Korea\NPC\Variable\devcat.mint',
    r'GameServer64_house\data\script\Korea\NPC\Variable\devcat.mint',
]

OLD_MSG = '`[开发猫] 新手礼包 3 万金币已发放，祝你在爱琳玩得开心！`'
NEW_MSG = '`绕着你转了两圈，把一小袋金币推到你脚边：「拿着吧，新来的。」`'
OLD_CNT = '`id:2000 count:30000`'
NEW_CNT = '`id:2000 count:3000`'

for rel in TARGETS:
    p = os.path.join(ROOT, rel)
    if not os.path.exists(p):
        print('SKIP missing:', p); continue
    raw = open(p, 'rb').read()
    text = raw.decode('utf-16-le')
    bom = text.startswith('\ufeff')
    body = text[1:] if bom else text

    n_msg = body.count(OLD_MSG)
    n_cnt = body.count(OLD_CNT)
    print(os.path.basename(os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(p))))),
          '| old_msg=', n_msg, 'old_cnt=', n_cnt)
    if n_msg != 1 or n_cnt != 1:
        print('  !! 锚点不符，跳过'); continue

    body = body.replace(OLD_MSG, NEW_MSG, 1).replace(OLD_CNT, NEW_CNT, 1)
    bak = p + '.bak_v3_' + time.strftime('%Y%m%d_%H%M%S')
    open(bak, 'wb').write(raw)
    open(p, 'wb').write((('\ufeff' if bom else '') + body).encode('utf-16-le'))
    print('  OK', os.path.getsize(p), 'B  backup', os.path.basename(bak))

print('--- verify ---')
for rel in TARGETS:
    p = os.path.join(ROOT, rel)
    t = open(p, 'rb').read().decode('utf-16-le')
    print('  3000=', 'count:3000' in t,
          '| 开发猫=', '开发猫' in t,
          '| 新文案=', '拿着吧，新来的' in t)
