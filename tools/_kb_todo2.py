# -*- coding: utf-8 -*-
import io
TODO = r'D:\G22_PROJECT_MEMORY\09_待办与后续计划.md'
with open(TODO, 'rb') as f:
    raw = f.read()
bom = raw.startswith(b'\xef\xbb\xbf')
t = raw.decode('utf-8-sig')

anchor = '| BUG-20261205-004 | P3 | 宠物卡停在「待发送」需角色在线发货 | 与「账号游戏登录认证 -1」有关，非商城本身问题 | 玩家上线后复核订单状态 |'
rows = '\n'.join([
 '| TODO-20261206-002 | **P0** | 开服前必须关掉旧进程再启动 | 巡检时 GameServer(x64) PID 14072 于 13:37:45 起、ClientD PID 14100 于 13:47:22 起，今日服务端改动与客户端 1.5.57 均未加载 | 关干净 → 走 `00_一键启动`（自带绑核）→ 客户端重开；验签到面板消失、3 个 `_shangdian` 不在、掉落 50 点券 |',
 '| TODO-20261206-003 | P1 | 1.5.57 实机验收 | pack 三处同 SHA `DF3864DC…`、清单 1638 条全通过、带 fp 实测 200 | 玩家更新后看域名跳转：`/book/china/` 与 `/dungeonboard/dungeonboard.aspx` 是否可访问 |',
 '| TODO-20261206-004 | P2 | pack 与 data 仍有 6 处不一致 | pet 三表 / itemdb / serverlist 两边不同；pack 优先所以当前不影响玩家 | 要么把 data 同步成新版，要么把 `UseDataFolder` 锁 0 并写进维护须知 |',
 '| TODO-20261206-005 | P3 | `package` 目录 20+ 个 433 MB `.bak`（约 9 GB） | 含 `470_SQ.pack.bad_1534`（433,580,115 B 坏包） | 待用户决定清理；必须用截断法（E-206），不能 Remove-Item |',
])

if 'TODO-20261206-002' in t:
    print('已存在，跳过')
else:
    assert anchor in t, '锚点未命中'
    t = t.replace(anchor, anchor + '\n' + rows, 1)
    with open(TODO, 'wb') as f:
        if bom:
            f.write(b'\xef\xbb\xbf')
        f.write(t.encode('utf-8'))
    print('09 插入 4 条待办（002~005），现 %d 字符' % len(t))
