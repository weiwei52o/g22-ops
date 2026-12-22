$ErrorActionPreference = 'Stop'

$doc = 'D:\g20s2\docs\G20魔改知识档案.md'
$section = @'

---

## 启动器 1.2.74：首次安装（空目录自动装客户端）

**触发原因**：用户问"发个启动器给别人，游戏他能自动下好吗"。实测发现：空文件夹里放启动器 → `ERROR: 客户端目录无效，已拒绝更新`，因为 `IsClientRoot` 要求「目录存在 + 有 package 子目录 + 根目录有 Client.exe」，全新机器永远不满足，形成鸡生蛋。

**改动（`D:\g22\_launcher_src6\G20Launcher\MainForm.cs`）**
- 新增字段 `freshInstallDir`，`ResolveClientDir()` 三个候选全失败后调用 `FindFreshInstallDir(text2, text)`。
- 新增 `IsFreshInstallDir()`：目录不存在但父目录存在，或目录存在且无 `package` 子目录、无任何子目录、无其他杂文件（只允许 g22launcher.exe*/server.txt/launcher.log/version.dat/verify_cache.txt/sync_last.txt）。
- 新增 `AskYesNo()`：背景线程用 `BeginInvoke` + `ManualResetEvent` 弹 MessageBox（不用同步 `Invoke`，避免阻塞死锁风险），180 秒超时按"否"。
- `CheckAndUpdate()` 的 `!clientRootValid` 分支：有候选 → 检查磁盘剩余（< 11811160064 B ≈ 11GB 直接拒绝并提示）→ 弹窗"是否在这里全新安装"→ 建 `client` 与 `package` → `clientRootValid=true`、`settingsFile` 补上 → 继续走原有同步流程。
- 新增静默开关：`server.txt` 里 `first_install=auto`（或 1/yes）跳过弹窗，供批量部署/自动化测试。

**实测（本机 DESKTOP-IAI62H7，空目录 D:\g22\_tools\freshtest）**
- 弹窗正常出现（`#32770`，标题「幽幽服启动器」，按钮 是(&Y)/否(&N)）。
- 确认后 40 秒内下到 8.28GB，全程结束 client 目录 **1639 个文件 / 10.13GB**，`sync summary: downloaded=0 checked=1637`、`version.dat written: 1.2.73`，清单 1637 条全部落地，`Client.exe 19628592 / ijl11.dll 472064 / ijlxx.ini 9775 / package\470_SQ.pack 427015722 / gfx1 3673438538 / gfx2 1397780876` 齐全。
- 客户端补丁链正常：`ijlxx_patchlog.txt` 有 `Mabinogi Lazy Patch 3.4.8`、`TCPNoDelay`、`Loading MabinogiPath.dll successful`、`Chainload successfully completed`；`features.xml.compiled 72599B` 由客户端自己生成。
- **未验证项**：本机 agent 会话无可见桌面/显卡上下文，直接起 `Client.exe` 必退 `ExitCode=-1`；用老客户端 `D:\MabinogiPotato` 做对照同样 -1，故判定为环境原因，真实桌面下的登录界面未在本机复现（UNKNOWN）。
- 自更新副作用：本地 exe 与清单不一致时，启动器会把清单里的 exe 覆盖本地（含降级）。第一轮空目录测试就触发了 `--after-update` 重启。**以后每次发新 exe 必须同时改清单 `G22Launcher.exe` 与 `root/G22Launcher.exe` 两条**，否则会被打回旧版。

**发布**：版本 1.2.74；`G22Launcher.exe` 4,167,680 B，sha256 `2daf166cfe64034129d71319ed917b53d38032b178bf0efcb788569f2d9ed14f`（`updates\G22Launcher.exe` 与 `updates\root\G22Launcher.exe` 同值）；`files.txt` 179,145 B / sha256 `580ce665950cf5e93f9f192b3e3d231425a5b5509d27fa60ffc5898f9fb4f4ed`；sig 344 B，双校验 True；外网 `version.txt=1.2.74`、`files.txt` 200、`files.txt.sig` 200。备份在 `D:\_backups\20261203_launcher_firstinstall\`。

**冒烟**：装好的目录再跑 1.2.74 → `version remote=1.2.74 local=1.2.74`、`verify cache loaded=1590`、`sync summary: downloaded=0 checked=1637`、6 秒内到 `log uploaded`。
'@

Add-Content -LiteralPath $doc -Value $section -Encoding utf8
Write-Output ('档案已追加，当前大小=' + (Get-Item $doc).Length)

$mem = 'C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
& $mem log -Type change -TaskId 'T-1274' -Title '启动器 1.2.74 增加首次安装（空目录自动装客户端）' `
  -Reason '裸启动器在空目录被 IsClientRoot 拒绝，玩家拿了启动器也装不了游戏' `
  -Files 'D:\g22\_launcher_src6\G20Launcher\MainForm.cs;D:\g22\_newshop\server\wwwroot\web\updates\G22Launcher.exe;D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt;D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt' `
  -Before 'G22Launcher.exe 4164608 f25e7747' -Method '新增 freshInstallDir / IsFreshInstallDir / FindFreshInstallDir / AskYesNo；空目录弹窗确认后建包目录并走正常同步；磁盘<11GB 拒绝；server.txt first_install=auto 可静默' `
  -BackupPath 'D:\_backups\20261203_launcher_firstinstall' `
  -Rollback '回滚 D:\_backups\20261203_launcher_firstinstall 的 5 个文件，version.txt 改回 1.2.73 并重签 files.txt.sig' `
  -Test '空目录 + first_install=auto 全自动安装：1639 文件 10.13GB，1637 条清单全 downloaded=0 checked=1637；装好后再跑 1.2.74 6 秒完成 log uploaded' `
  -Result '成功' -Status '成功' `
  -Evidence 'sync summary: downloaded=0 checked=1637; client files=1639 GB=10.13; version.txt 外网=1.2.74; files.txt.sig 344B 双校验 True'

& $mem log -Type failure -TaskId 'T-1274' -Title '本机无法验证 Client.exe 到登录界面（无桌面会话）' `
  -Reason '想端到端验证"装完就能玩"，但 agent 会话没有可见桌面' `
  -Files 'D:\g22\_tools\freshtest\client\Client.exe' `
  -Method '空目录装完后直接 Start-Process Client.exe；再用老客户端 D:\MabinogiPotato 做对照' `
  -Test '两处 Client.exe 均 15 秒内退出 ExitCode=-1；补丁日志正常到 Chainload successfully completed' `
  -Result '环境限制，非安装缺陷（对照实验成立）' -Status '失败' `
  -Evidence '新装与老客户端 ExitCode 均 -1；features.xml.compiled 72599B 正常生成'
