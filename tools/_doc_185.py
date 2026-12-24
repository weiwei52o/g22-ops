# -*- coding: utf-8 -*-
p = r"D:\g20s2\docs\G20魔改知识档案.md"
txt = """
### 185. 排查：玩家"打字就掉线"（2026-12-05 19:55–19:58，柠檬/888888）

**结论**：不是服务端踢人，不是反外挂判定，是**客户端连接被异常掐断**。

**证据链**（服务端日志在 Windows 事件日志，Provider = `MabiEventLog`，不是 Log 目录里的文件——Log 目录全是 0/2 字节，因为 `ServerInfo.ini` 的 `[LOG] SOURCE = MabiEventLog` 走的是事件日志）：

```
19:57:03  607 character (1048576)+(566001) with client id (25) was disconnected by error (64)
19:57:03  [柠檬.(4503599627936497/4)888888@频道1] with account '888888' leaved game. ip 60.175.10.210. playtime (1504)
19:58:37  [柠檬...888888] entered game ... 重登
```
同日 19:31:18 同一角色（client id 24）也是 `error (64)`；15:15:09 是账号 <受保护账号> 的角色 565000 出现一次 `error (64)`。

**全天断开码分布**：`error (3)` 34 次（正常点退出，如 20:04:09 幽幽宝宝 playtime 2720）；`error (64)` 3 次（异常中断）。

**排除项**：
- 全天事件日志内 `clientHacking` / `Unusual client` / `packets during` 命中 0 → 不是包数量检测、不是反作弊判定。
- `[PACKET_COUNT_CHECK] ACTIVE_ON_START = false`、`PENALTY_POLICY = log` → 该检测本来就没开。
- 我的客户端改动（1.5.44 智能资讯 `db\\layout2\\smartcontent\\smartcontentmain.xml`、1.5.46 `eventpopupbuttonlistview.xml`、1.5.48 gfx1 图标）**都不在聊天链路**；`db\\layout2` 下 17 个含 chat 的布局文件均未修改。

**判断**：`error (64)` = 客户端进程直接消失（闪退）或 TCP 被异常切断。最可能是**客户端当时正在更新（19:xx 我们连发 1.5.45/1.5.46），pack 处于新旧混合状态，打字时加载聊天 UI 崩溃**。

**处置**：让玩家完整更新到 1.5.48（增量 1~2MB）后再测；若仍掉，索取客户端目录下 `.mdmp`/崩溃日志。

**经验**：以后查掉线先看 `Get-WinEvent -ProviderName MabiEventLog`，别翻 `Log\\` 目录（那里是空的）。

"""
with open(p, "a", encoding="utf-8", newline="\n") as f:
    f.write(txt)
import os
print("档案已追加，当前大小", os.path.getsize(p))
