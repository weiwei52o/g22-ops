import shutil, os, time

ROOT = r'D:\g22\_newshop\server'
TARGETS = [
    r'GameServer64_ch1\data\script\Korea\NPC\Variable\devcat.mint',
    r'GameServer64_house\data\script\Korea\NPC\Variable\devcat.mint',
]

CREATE_BLOCK = "\t{\r\n\t\tshop npcshop;\r\n\r\n\t\tnpcshop = me.CreateShop(`TestShop_DevCat`, true);\r\n\r\n\t\tif (!npcshop.IsNull())\r\n\t\t{\r\n\t\t\tme.Echo(`devcat shop created`);\r\n\t\t\tnpcshop.AddTab(`devCAT`);\r\n\t\t\tnpcshop.AddTab(`hidden`);\r\n\t\t}\r\n\t}"

CREATE_REPL = "\t// 本服：TestShop_DevCat 商店配置不存在，创建必失败刷日志，已移除"

TALK_ANCHOR = "{\r\n\tdungeon2 _dungeon;"

WELFARE = ("{\r\n"
"\t//////////////////////////////////////////////////////////////////////////\r\n"
"\t// 本服新增：新手福利礼包（一次性，累计等级 + 当前等级 <= 100）\r\n"
"\t//////////////////////////////////////////////////////////////////////////\r\n"
"\tif (player.GetDataU64(`devcat_welfare`) < 1 && (player.GetCumLevel() + player.GetLevel()) <= 100)\r\n"
"\t{\r\n"
"\t\tplayer.AddItemEx(`id:2000 count:30000`, false);\r\n"
"\t\tplayer.SetDataU64(`devcat_welfare`, 1);\r\n"
"\t\tplayer.ShowTalkMessage(me, `[开发猫] 新手礼包 3 万金币已发放，祝你在爱琳玩得开心！`);\r\n"
"\t\treturn;\r\n"
"\t}\r\n"
"\r\n"
"\tdungeon2 _dungeon;")

stamp = time.strftime('%Y%m%d_%H%M%S')
for rel in TARGETS:
    p = os.path.join(ROOT, rel)
    if not os.path.exists(p):
        print('SKIP missing:', p); continue
    raw = open(p, 'rb').read()
    text = raw.decode('utf-16-le')
    bom = text.startswith('\ufeff')
    body = text[1:] if bom else text

    if 'devcat_welfare' in body:
        print('ALREADY PATCHED:', p); continue

    n1 = body.count(CREATE_BLOCK)
    n2 = body.count(TALK_ANCHOR)
    print(os.path.basename(p), '| create_block=', n1, 'talk_anchor=', n2)
    if n1 != 1 or n2 != 1:
        print('  !! anchor mismatch, skip'); continue

    body = body.replace(CREATE_BLOCK, CREATE_REPL, 1)
    body = body.replace(TALK_ANCHOR, WELFARE, 1)

    bak = p + '.bak_welfare_' + stamp
    shutil.copy2(p, bak)
    out = ('\ufeff' if bom else '') + body
    open(p, 'wb').write(out.encode('utf-16-le'))
    print('  OK ->', os.path.getsize(p), 'B  backup', os.path.basename(bak))

print('--- verify ---')
for rel in TARGETS:
    p = os.path.join(ROOT, rel)
    if not os.path.exists(p): continue
    t = open(p, 'rb').read().decode('utf-16-le')
    print(rel.split('\\')[0],
          '| welfare=', 'devcat_welfare' in t,
          '| shop_removed=', 'TestShop_DevCat' not in t,
          '| no_AddItemBundle=', 'AddItemBundle' not in t,
          '| lines=', t.count('\n')+1)
