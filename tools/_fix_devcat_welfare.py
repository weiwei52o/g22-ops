import shutil, os

p = r"D:\g22\_newshop\server\GameServer64_ch1\data\script\Korea\NPC\Variable\devcat.mint"
bk = r"D:\g22\_backup\devcat_welfare_20261205\devcat.mint.bak"
os.makedirs(os.path.dirname(bk), exist_ok=True)
shutil.copy2(p, bk)

raw = open(p, 'rb').read()
if raw[:2] == b'\xff\xfe':
    bom = b'\xff\xfe'
    text = raw[2:].decode('utf-16-le')
elif raw[:3] == b'\xef\xbb\xbf':
    bom = b'\xef\xbb\xbf'
    text = raw[3:].decode('utf-8')
else:
    bom = b''
    text = raw.decode('utf-8')

nl = '\r\n' if '\r\n' in text else '\n'

old_login = nl.join([
 "\t{",
 "\t\tshop npcshop;",
 "",
 "\t\tnpcshop = me.CreateShop(`TestShop_DevCat`, true);",
 "",
 "\t\tif (!npcshop.IsNull())",
 "\t\t{",
 "\t\t\tme.Echo(`devcat shop created`);",
 "\t\t\tnpcshop.AddTab(`devCAT`);",
 "\t\t\tnpcshop.AddTab(`hidden`);",
 "\t\t}",
 "\t}",
])
new_login = nl.join([
 "\t// 本服改造：TestShop_DevCat 商店配置不存在，创建必失败刷日志，该段已移除",
 "\t// DevCat 改为新手福利 NPC，逻辑见 OnTalk 顶部",
])

if old_login not in text:
    raise SystemExit("ERROR: OnLogin shop block not found")
text = text.replace(old_login, new_login, 1)

anchor = nl.join([
 "//   \uc774 \ud568\uc218\uac00 \ubd88\ub9b0 \uc2dc\uc810\uc5d4 \ud074\ub77c\uc774\uc5b8\ud2b8\uc5d0 \ub300\ud654\ucc3d\uc774 \ub5a0 \uc788\ub294 \uc0c1\ud0dc\ub2e4",
 "//////////////////////////////////////////////////////////////////////////////////",
 "{",
 "\tdungeon2 _dungeon;",
])
if anchor not in text:
    raise SystemExit("ERROR: OnTalk anchor not found")

welfare = nl.join([
 "//   \uc774 \ud568\uc218\uac00 \ubd88\ub9b0 \uc2dc\uc810\uc5d4 \ud074\ub77c\uc774\uc5b8\ud2b8\uc5d0 \ub300\ud654\ucc3d\uc774 \ub5a0 \uc788\ub294 \uc0c1\ud0dc\ub2e4",
 "//////////////////////////////////////////////////////////////////////////////////",
 "{",
 "\t//////////////////////////////////////////////////////////////////////////",
 "\t// 本服新增：新手福利礼包（一次性，累计等级+当前等级 <= 100）",
 "\t//////////////////////////////////////////////////////////////////////////",
 "\tif (player.GetDataU64(`devcat_welfare`) < 1 && (player.GetCumLevel() + player.GetLevel()) <= 100)",
 "\t{",
 "\t\tstring welfareReply;",
 "\t\tplayer.ShowTalkMessage(me, [\"[开发猫] 新手礼包，要拿吗？\"]);",
 "\t\twelfareReply = player.SelectInTalk();",
 "\t\tif (welfareReply.Left(1) == `@`)",
 "\t\t{",
 "\t\t\tplayer.AddItemBundle(`id:2000 count:30000`, true);",
 "\t\t\tplayer.SetDataU64(`devcat_welfare`, 1);",
 "\t\t\tplayer.ShowTalkMessage(me, [\"[开发猫] 礼包已发放，祝你在爱琳玩得开心。\"]);",
 "\t\t\treturn;",
 "\t\t}",
 "\t}",
 "",
 "\tdungeon2 _dungeon;",
])
text = text.replace(anchor, welfare, 1)

out = text.encode('utf-16-le' if bom == b'\xff\xfe' else ('utf-8'))
open(p, 'wb').write(bom + out)

print("bom:", bom.hex())
print("size:", len(bom + out))
print("braces:", text.count('{'), text.count('}'))
print("OK")
