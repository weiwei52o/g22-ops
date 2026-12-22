# -*- coding: utf-8 -*-
import io

EXP = r'D:\G22_PROJECT_MEMORY\10_通用技术经验.md'
TODO = r'D:\G22_PROJECT_MEMORY\09_待办与后续计划.md'

def read_keep(p):
    with open(p, 'rb') as f:
        raw = f.read()
    bom = raw.startswith(b'\xef\xbb\xbf')
    txt = raw.decode('utf-8-sig')
    return txt, bom

def write_keep(p, txt, bom):
    with open(p, 'wb') as f:
        if bom:
            f.write(b'\xef\xbb\xbf')
        f.write(txt.encode('utf-8'))

# ---------- 10 追加经验 ----------
add10 = """
## 六、2026-12-06 深度排查提取（客户端与服务端口径）

### E-105 客户端读取顺序：pack 优先、data 兜底（CONFIRMED 2026-12-06，推翻此前"data 目录无效"的误判）
- 配置文件：`D:\\MabinogiPotato\\ijlxx.ini` 里 `UseDataFolder=0`，字面看像"不用 data"，实际含义是**不优先**，不是不读。`ijlxx_patchlog.txt` 记 `Patch initialization successful: UseDataFolder.`。
- 正向证据：pack 内 `local\\xml\\` 只有 149 个语言表、data 有 179 个，差的 30 个里 `basiceventlist.china.txt` 被 `db\\BasicEventList.xml` 引用 **1306 次**、`compensationtable.china.txt` 被引用 222 次，游戏内活动列表显示正常 → 缺表时回落 data 生效。
- 反向证据：`db\\ServerList.xml` 两边都有，pack 是"幽幽洛奇"（964 B）、data 是"洛奇"（940 B），登录界面一直显示"幽幽洛奇" → 两边都有时 pack 赢。
- **结论**：改 `data\\` 里已有 pack 同名条目的文件＝白改。要生效必须改 pack。
- 复核方法：先解 pack 索引看有没有同名条目，再决定改哪边。

### E-106 读 pack 内条目内容与"任意空档当槽位"（CONFIRMED 2026-12-06）
- 索引条目 = 变长名字（nt≤3 定长 `0x10×(nt+1)`、nt=4 固定 `0x5F`、nt=5 带 4 字节长度）+ 64 字节 `<IIIIII>` = `(seed, zero, off, csize, usize, flag)`。
- 取内容：`zlib.decompress(mt_crypt(blob, seed))`，`mt_crypt` 在 `D:\\g22\\_tools\\pack_tools\\patch_pack.py`，是对称流加密。
- 槽位只是打包器概念，客户端只认索引里的 `(off,csize,usize)`。**只要写进任何未被引用的物理空档，再改索引指向它，就等于换掉了这个条目**。
- 空档扫描用 `_find_free.py`；写入用 `place_pack_free.py <pack> <内部路径> <新文件> <目标off>`（内置 mt_crypt + zlib9 + 重叠校验 + 解出复核）。
- 铁律不变：**包大小必须恒定、禁止包尾追加**，否则启动器会全量下整包。

### E-107 网关 `dl.ashx` 必须带 `X-G22-FP`，否则只是 295 字节引导清单（CONFIRMED 2026-12-06）
- 源码 `D:\\g22\\_newshop\\server\\wwwroot\\web\\dl.ashx` 第 45 行 `req.Headers["X-G22-FP"]`；不带且库里 fp 非空 → 返回 `machine locked`（第 54 行）。
- 未授权时 `Launcher/files.txt` 与 `.sig` 回 `_master\\Launcher\\files.boot.txt`（**295 B，只有 `G22Launcher.exe` 一行**）。
- **这是最容易误判成"授权过期/服务器坏了"的地方**。测授权链路必须这样测：
  ```powershell
  Invoke-WebRequest -Headers @{'X-G22-FP'='bb7cd94978b4748a'} 'http://rd.343499.xyz:18085/dl.ashx/c4f87d61822c/Launcher/files.txt'
  ```
- 注意 `version.txt` 无论授权都放行（第 77-81 行），所以"version 能取到"不代表授权正常，要看 `files.txt` 是不是 179,302 B。

### E-209 服务端有 4 份数据目录，改一份等于没改（CONFIRMED 2026-12-06）
- 四个目录：`GameServer64_ch1`、`GameServer64_house`、`NpcClient_ch1`、`NpcClient_house`。
- **NpcClient 的表在子目录 `data\\db\\`**（`NPC.xml`、`ItemDropType.xml`、`NewAttendance2017Desc.xml`、`itemdb.xml`、`Production.xml`、`Synthesis.xml`、`urls.xml`），目录根只有 `NPCAccount.xml`/`NPCClient.xml` 和 Log —— 历史上有改动只落到根目录而完全没生效。
- 判同名文件是否同步的可靠办法：比 SHA，不比大小（服务端 UTF-8、pack 内 UTF-16，大小天然差约 2 倍，按大小比会造出一堆假差异）。

### E-306 改完文件不等于生效：进程不重启就还是旧数据（工作方法，2026-12-06 踩到）
- 巡检时 GameServer(x64) 是 13:37:45 起的、ClientD 是 13:47:22 起的，当天下午所有服务端改动和客户端 1.5.57 都没被加载。
- 收尾必须核一遍进程启动时间 vs 文件修改时间；交接口径固定为"先关干净旧进程 → 走 `00_一键启动` → 客户端重开"。
"""

t, b = read_keep(EXP)
if 'E-105 客户端读取顺序' in t:
    print('10 已含本轮经验，跳过')
else:
    t = t.rstrip('\n') + '\n' + add10
    write_keep(EXP, t, b)
    print('10 追加 5 条经验，现 %d 字符' % len(t))

# ---------- 09 更新待办表 ----------
t9, b9 = read_keep(TODO)

old002 = '| TODO-20261205-002 | P1 | `G22_DB_DailyBackup` 05:00 自然触发未验证 | 手动 `/Run` 已成功（Last Result=0、四库校验通过）；自然触发要等 12-06 05:00 | 12-06 上午查 `D:\\g22\\_backup\\backup.log` 与 `daily` 目录是否新增当日文件 |'
new002 = '| TODO-20261205-002 | ~~P1~~ | ~~`G22_DB_DailyBackup` 05:00 自然触发未验证~~ **已完成 2026-12-06** | 12-06 05:00:01 自然触发成功：四库全 OK 校验通过、Last Result=0、Next 12-07 05:00；顺带截断 NpcClient_ch1 日志 277.3 MB | 已闭环，保留备查 |'

if 'TODO-20261206-001' in t9:
    print('09 已含本轮待办，跳过插入')
    if old002 in t9:
        t9 = t9.replace(old002, new002)
        write_keep(TODO, t9, b9)
        print('09 仅更新 002 状态')
else:
    if old002 in t9:
        t9 = t9.replace(old002, new002)
    else:
        print('WARN: 002 原行未精确命中，跳过替换')

    anchor = '| BUG-20261205-004 | P3 | 宠物卡停在「待发送」需角色在线发货 | 与「账号游戏登录认证 -1」有关，非商城本身问题 | 玩家上线后复核订单状态 |'
    newrows = anchor + '\n' + '\n'.join([
        '| TODO-20261206-001 | **P0** | 开服前必须关掉旧进程再启动 | 巡检时 GameServer(x64) PID 14072 于 13:37:45 起、ClientD PID 14100 于 13:47:22 起，今日服务端改动与客户端 1.5.57 均未加载 | 关干净 → 走 `00_一键启动`（自带绑核）→ 客户端重开；验证签到面板消失、3 个 `_shangdian` NPC 不在、掉落为 50 点券 |',
        '| TODO-20261206-002 | P1 | 1.5.57 实机验收 | pack 三处同 SHA `DF3864DC…`、清单 1638 条全通过、授权链路带 fp 实测 200 | 玩家更新后看域名跳转：`/book/china/` 与 `/dungeonboard/dungeonboard.aspx` 是否可访问 |',
        '| TODO-20261206-003 | P2 | pack 与 data 仍有 6 处不一致 | pet 三表 / itemdb / serverlist 两边不同；pack 优先所以当前不影响玩家 | 要么把 data 同步成新版，要么把 `UseDataFolder` 锁死为 0 并写进维护须知 |',
        '| TODO-20261206-004 | P3 | `package` 目录 20+ 个 433 MB `.bak`（约 9 GB） | 含 `470_SQ.pack.bad_1534`（433,580,115 B 坏包） | 待用户决定清理；清必须用截断法（E-206），不能 Remove-Item |',
    ])
    if anchor in t9:
        t9 = t9.replace(anchor, newrows)
        write_keep(TODO, t9, b9)
        print('09 插入 4 条新待办，现 %d 字符' % len(t9))
    else:
        print('WARN: 09 锚点未命中，未插入')
