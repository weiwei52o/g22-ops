# server_root/_deprecated ｜ 不纳入有效启动入口的脚本

本目录存放**保留内容但不作为有效启动入口**的历史脚本。谁都不应该指望双击它们能跑通。

---

## 10_频道进度监视.bat（2026-12-24 移入，G22-330）

### 它本来是干什么的

2026-11-29（台账 `CHG-20261129-007`，任务 T-047）新增。原因写得很清楚：

> 游戏服控制台是块缓冲，初始化完成才一次性刷屏，用户看不到启动过程中的实时状态。

所以做了一个采样器：每 8 秒打印一行 —— 已用时 / 工作集 MB / 线程数 / CPU 秒 / 最新日志大小 / 端口状态；一旦 21020 进入 LISTEN 就打印 `CH01 is up.` 并退出。**只读采样，不碰 GameServer 进程。**

### 为什么现在不能用

它是一层薄壳，真正的实现是 `watch_ch01.ps1`：

```
powershell -NoProfile -ExecutionPolicy Bypass -File "D:\g22\_tools\watch_ch01.ps1"
```

三个断点，任何一个都让它跑不起来：

1. `D:\g22\_tools` 现在是 junction → `D:\G22_CENTER\05_Tools\Scripts\_tools`，而该目录里**没有** `watch_ch01.ps1`（G22-278 迁移时没有把它搬过去）。
2. 脚本实现其实还在，但躺在仓库的 `tools/watch_ch01.ps1`（2,117 B，SHA256 `E4590B53…D7F74A`）和旧备份 `01_Server\Server_Backups\_backups\unlink_server_yd_20261206_2125\_tools\watch_ch01.ps1`（2,118 B，`E4A91493…`）里。两者只差 1 字节：脚本内 `$Log` 的路径从 `D:\g22\server_yd\server\GameServer64_ch1\Log` 改成了 `D:\g22\_newshop\server\GameServer64_ch1\Log`（仓库版较新）。
3. 即使把脚本放到位，脚本内部 `$Log` 仍写死旧树路径，未指向 `D:\G22_CENTER\01_Server\Production\GameServer64_ch1\Log`。

### 还有没有价值

有，但不高：

- 现在 `_start_all.ps1` 本身已逐项打印 `[启动] / [OK] 端口已监听 (用时 Ns) / [等待] 主线服 21020 / 房屋服 11031`，一键启动时基本不需要额外监视。
- 它真正有用的场景是**单独双击 `06_主频道_CH1.bat`** 手动起 CH1 时——那时控制台块缓冲、8-10 分钟不出字，容易误判卡死。
- 218 行不到的采样逻辑，重写成本极低。

### 结论与后续（待批准，本轮不动生产）

**不纳入有效启动入口**。要恢复，需要成对做两件事：

1. 把 `tools/watch_ch01.ps1` 落位到 `D:\G22_CENTER\05_Tools\Scripts\_tools\watch_ch01.ps1`，并把脚本内 `$Log` 改为 `D:\G22_CENTER\01_Server\Production\GameServer64_ch1\Log`；
2. 回填 `10_频道进度监视.bat` 到生产根目录，bat 内路径写成新的 `_tools` 位置。

两件都做之前，这个 bat 留在本目录，不要复制回生产。
