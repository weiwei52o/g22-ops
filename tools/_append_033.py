# -*- coding: utf-8 -*-
import io
p = r'D:\g20s2\docs\G20魔改知识档案.md'
txt = """

---

## TOOL-20261214-033 重启诊断：CH1 的「42MB/100%CPU」不是卡死，是超慢初始化（勿杀）

**现象（容易误判成崩溃）**：执行 `06_主频道_CH1.bat` 后，`GameServer(x64)` 长时间停在
**工作集 42MB 恒定、单线程 100% CPU、线程数从 8 递减到 3、零 TCP 连接、零磁盘写入**，
`Log\\Common\\Log20261214.cri` 完全不长（日志句柄在启动后期才打开）。
本次实测：**21:57:40 启动 → 22:07:42 才写第一行日志（约 10 分钟）**，随后内存从 42MB 直接爬到 3.6GB，
21020/11022 正常监听。所以这段 42MB 阶段是**正常的慢初始化**（吃满一个核在算），**绝不能当成卡死 kill**。
备注：`06_主频道_CH1.bat` 注释写的"3-8 分钟自检"偏短，本机实测冷启动可达 10-12 分钟（6 核机器，`/AFFINITY 18` 只给了 CPU1+CPU4 两个核）。

**诊断手段（下次直接用）**：
1. `Get-Process -Id <pid> | Select WorkingSet64,CPU,Threads.Count` + `Get-NetTCPConnection -OwningProcess <pid>`：卡死=有端口残留/无增长；慢初始化=CPU 稳定涨、无连接、无窗口。
2. 枚举窗口：`EnumWindows` + `GetWindowThreadProcessId`，只有 `ConsoleWindowClass`、**没有 `#32770`** ⇒ 不是弹了"文件加载失败"的模态框在等人点。
3. 看 `Log\\Common\\Log20261214.cri` 的**写入时间**是否已经推进；log 没打开说明还在极早期阶段。
4. `Log\\Error\\20261214.txt` 每次启动只写一行时间戳分隔，属正常。

**已知无害噪音**：`esl::CFileSystem::ShowFileLoadFailMsgBox … File load failed: puzzle_20190901_Anniversary.mint / comDamage.mint`
（这两个文件在 `data` 下确实不存在），历史 13:37 / 19:09 / 21:39 / 22:07 多次出现，服务端照常起得来，**不要为它改 ini**。

**本次为保启动，把 4 个脚本退回"改造前"版本**（脚本本体不在 `Item` 之外，只影响这 4 个物品）：
`item50002010.mint`(17,389B) / `item50100040.mint`(85,494B) / `item92393.mint`(2,792B) / `item50100039.mint`(3,076B)，
ch1+house 各一份。原因：官方版用了 `ShowExchange / ShowRecoupList / ShowRecover / GetCouponData / GetCouponDesc /
AddExchange / GetRecoupData / SaveScoreData / SaveRecoupData / ChangeRecoupData / GetItemMaxTime` 这一整族**券/兑换 UI API**，
全服 4,934 个脚本里**只有 item50002010 一个用到**，本服 build 未必支持，风险最高。
静态排查工具：`D:\\g22\\_tools\\_audit_script_api.py`（统计"只有 1~3 个脚本调用"的 API，快速找不兼容嫌疑）。
其余 40 个官方还原（含 93848 学生时代、92394/92395/92396 三宝箱、37 个换 id）**保留官方版并已随本次启动成功加载**。

**点券箱现状**：`item60010031.mint` = `additemex(id:2070 count:1000 rewardview:true)`、`item50100950.mint` = `count:10000`
（用本服原能跑的简易写法，绕开官方 `UseKeepBundleItem` 那套不确定 API），ch1+house 两份一致。

**重启正确姿势**：`09_停止全部服务端.bat` 全停 → `00_一键启动全部.bat`（或分步 06/07/08/08b）→
**然后什么都别做，等 10-15 分钟**，直到 `21020`（CH1）、`11031/11033`（HOUSE）出现在 `Get-NetTCPConnection -State Listen` 里。
本轮最终状态：CH1 3.6GB/21020+11022、HOUSE 1.4GB/11031+11033、LoginServer2 21000、XMLDB 13001、Auth 15001、
Messenger 8002、CashShop 93MB、Auction 514MB、Coordinator 225MB、redis-server **监听 8379**（不是 6379）、更新站 18085、ClientD ×2（1350/1065MB）。
"""
with io.open(p, 'a', encoding='utf-8', newline='') as f:
    f.write(txt)
print('appended, new size', __import__('os').path.getsize(p))