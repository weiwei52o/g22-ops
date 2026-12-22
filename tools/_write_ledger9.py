# -*- coding: utf-8 -*-
import io, os

STATUS = r'D:\G22_PROJECT_MEMORY\01_当前项目状态.md'
VERS = r'D:\G22_PROJECT_MEMORY\07_文件版本与SHA256.md'

block = """
### ★ 2026-12-06 15:55 最新（本轮深度排查收尾，速查以此为准）

**版本**：客户端 `470_SQ.pack` = **1.5.57**，433,534,938 B，sha `DF3864DC…`（三处一致：`D:\\MabinogiPotato\\package` / `_master\\updates\\package` / `wwwroot\\web\\updates\\package`）。
三通道 `version.txt` = 1.5.57，`files.txt` 179,302 B（470 行 sha 已同步 `df3864dc`），`.sig` 各 344 B 自校验通过；更新清单 **1638 条全部通过**（存在性+大小+sha）。

**本轮完成**
- **客户端读取顺序定案（CONFIRMED）**：**pack 优先 → data 兜底**。`D:\\MabinogiPotato\\ijlxx.ini` 的 `UseDataFolder=0` 意为"不优先"，不是"不读"。
  证据：pack 内 `local\\xml\\` 只有 149 表、data 有 179，缺的 `basiceventlist.china.txt` 被 `BasicEventList.xml` 引用 **1306 次**、`compensationtable.china.txt` 被引用 222 次，游戏内显示正常 → 回落 data 生效；
  反证：`db\\ServerList.xml` 两边都有，pack 是"幽幽洛奇"、data 是"洛奇"，登录界面显示"幽幽洛奇" → 两边都有时 pack 赢。
  **结论：改 data 里已有 pack 同名条目一律无效。**
- 修 pack 内 `db\\urls.xml`（CHG-20261206-013）：`BookContentsAddress` `/china/`→`/book/china/`、`LogoutCommercialPage` `/`→`/dungeonboard/dungeonboard.aspx`，用 `place_pack_free.py` 写进空档 off=**426,151,038**（csize 2,685 / usize 116,220），包大小不变。
- 12/5 在 data 上的两处改动定性：`urls.xml` **白改**（pack 有同名，且 pack 优先）；`gfx\\gui\\GUI_shiningCoin_popup.dds` **没白改**（gfx1 里 csize=4,491 正好等于 zlib9(16,512)，同源）。
- pack 内签到数据复核：`newattendance2017desc.xml` MaxDay=0（1 处）、`attendance.xml` TotalDay 全 0（36 处）。

**服务端（文件已对齐；进程仍是 13:37:45 起的旧进程，未加载今日改动）**
- 4 份 `NPC.xml` 全 `92FDF13E5D0F76AF` / 4,189,544（签到组 use=false、3 个 `_shangdian` 已清）
- 4 份掉落表全 `BB6B9E9BDBA5ADDD` / 849,460
- 4 份 `NewAttendance2017Desc.xml` 8,296（MaxDay=0）、4 份 `Attendance.xml` 58,182（TotalDay 全 0）
- NpcClient 的表在 `NpcClient_*\data\db\`（不是目录根）
- **开服前必须把旧进程关干净再走 `00_一键启动`**，否则签到关闭/NPC 清理/掉落表同步都不会生效

**授权网关（CONFIRMED 实测）**
- `c4f87d61822c`（服主本机-新）：enabled=1、pending=0、dev_channel=1、fp=`bb7cd94978b4748a`
- **`dl.ashx` 必须带请求头 `X-G22-FP`**（dl.ashx 第 45 行 `req.Headers["X-G22-FP"]`）。不带 → 只回 295 B 的 `Launcher\\files.boot.txt`（内容仅 G22Launcher.exe 一行），**这不是授权过期**
- 带头的实测：`version.txt`→1.5.57、`files.txt`→179,302 B/1642 行、`updates/package/470_SQ.pack` HEAD→200 / Content-Length 433,534,938

**遗留隐患（未处理）**
- pack 与 data 仍有 6 处不一致（pet 三表 / itemdb / serverlist / urls 已修）→ 若有人把 `UseDataFolder` 改成 1，旧数据立刻接管
- `package` 目录 20+ 个 433 MB `.bak`（约 9 GB）+ `470_SQ.pack.bad_1534`（433,580,115 B）
- pack 缺 30 个语言表，依赖 data 兜底 + 启动器下发（清单 156 条 `data/local/*`）

"""

# 插入到总览标题之后
t = io.open(STATUS, encoding='utf-8-sig').read()
anchor = '> 本节由"整理知识库"时按磁盘实测重写。'
if '### ★ 2026-12-06 15:55 最新' in t:
    print('01 已含本轮块，跳过')
else:
    i = t.find(anchor)
    if i < 0:
        # 退化为插在文件标题之后
        i = t.find('\n\n')
        j = t.find('\n', i + 2)
        t = t[:j+1] + block + t[j+1:]
    else:
        j = t.find('\n', i)
        t = t[:j+1] + block + t[j+1:]
    io.open(STATUS, 'w', encoding='utf-8-sig').write(t)
    print('01 已插入 2026-12-06 最新块，现 %d 字符' % len(t))

rows = [
    (r'D:\MabinogiPotato\package\470_SQ.pack', 'DF3864DCD4089E6635001742EEFF0152D60731307654B83951CD8C673AEBDF2F', 433534938, '2026-12-06 15:47:08'),
    (r'D:\g22\_newshop\server\_master\updates\package\470_SQ.pack', 'DF3864DCD4089E6635001742EEFF0152D60731307654B83951CD8C673AEBDF2F', 433534938, '2026-12-06 15:47:08'),
    (r'D:\g22\_newshop\server\_master\updates\package\470_SQ.pack.chunks', 'EB677FA2ECCBE5A24679BAD99FADB789DF80CD43A12053491620B57F0FB705E9', 21001, '2026-12-06 15:47:27'),
    (r'D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack.chunks', 'EB677FA2ECCBE5A24679BAD99FADB789DF80CD43A12053491620B57F0FB705E9', 21001, '2026-12-06 15:47:27'),
    (r'D:\g22\_newshop\server\_master\Launcher\files.txt', 'F262491B6093173BDE0EA89723864A8F0249FB4D6CF01F8D85D892F421FDAFB7', 179302, '2026-12-06 15:47:36'),
    (r'D:\g22\_newshop\server\_master\Launcher\version.txt', '18DCB66914AFBD9DA23F024890E7C5C39305B9B1EA2FC22653D25BCC7A9032F7', 7, '2026-12-06 15:47:36'),
    (r'D:\g22\_newshop\server\_master\Launcher\files.txt.sig', '6A8B85169F9C804C51E0B44FE0E7770420992896D2B38FE9AFACFFEB46BEEEA5', 344, '2026-12-06 15:47:40'),
    (r'D:\g22\_newshop\server\_master\Launcher_dev\files.txt', '82CAEBD10E40EBB32A91DA461F619F8D23FB87E7AACEFAD2C1860760391350D0', 179302, '2026-12-06 15:47:36'),
    (r'D:\g22\_newshop\server\_master\Launcher_pub\files.txt', '82CAEBD10E40EBB32A91DA461F619F8D23FB87E7AACEFAD2C1860760391350D0', 179302, '2026-12-06 15:47:36'),
]
vt = io.open(VERS, encoding='utf-8-sig').read()
add = []
for p, h, sz, mt in rows:
    if h in vt:
        continue
    add.append('| `%s` | `%s` | %d | %s |  |' % (p, h, sz, mt))
if add:
    io.open(VERS, 'a', encoding='utf-8-sig').write('\n'.join(add) + '\n')
    print('07 追加 %d 行，现 %d 字符' % (len(add), len(io.open(VERS, encoding='utf-8-sig').read())))
else:
    print('07 无新增行')
