$ErrorActionPreference = 'Continue'
$doc = 'D:\g20s2\docs\G20魔改知识档案.md'
$sec = @'

## 启动器 1.2.75：不自降级保护 + 首装引导离线包（2026-12-03）

**背景**：启动器的自更新是按清单体积/哈希覆盖本地 exe。只要本地 exe 比清单里的大，启动时就会被"更新"成小版本（降级），玩家自己换的新版会被打回；1.2.74 空目录测试时已实际踩到。

**改动（MainForm.cs 三处）**
1. 同步循环：本条目路径等于运行中的 exe 时，若"本地体积 > 清单体积"，直接 `skip`，日志 `sync: G22Launcher.exe 本地=... 远端=... => 保留本地（不降级）`。
2. `ApplySelfUpdate`：`*.pending` 比本地 exe 小时拒绝换壳，删掉 pending 并记 `self-update skip: pending 比本地小...`。
3. 首次安装弹窗（`AskYesNo`）：文案改为先推荐"到玩家群/网盘下离线整包，解压后放启动器即可"，再问是否仍要在线装 10.9GB。

**逃生开关**：`server.txt` 里 `force_self_update=1` 可绕过以上保护，强制按清单覆盖（发一个尺寸更小的新版时用）。

**发布**：exe 4,168,704B / sha256 `edd1d4ab8fc5c1c90375361aefda76580450235304a2a48f6b8fbe30513034e5`，`updates\G22Launcher.exe` 与 `updates\root\G22Launcher.exe` 同值；`files.txt` 两条同步改写，`files.txt.sig` 重签（344B，sha256 `26f4ffe4f5e4edd73783baac137c438f1f7ebf508c503c18a93b8e4cf40e68b9`）；`version.txt`=1.2.75。

**验证**：临时目录放新版跑一轮 → `保留本地（不降级）`、exe 未被覆盖；线上 `version.txt`=1.2.75、`updates\G22Launcher.exe` HEAD=4168704；旧版 1.2.74 跑一轮 → 正常下载 4168704 的 pending（向上更新路径未受影响）。

**坑**：清单里的 `G22Launcher.exe` 只对"启动器和客户端在同一目录"的情况算自更新；启动器放在客户端外层时，清单会把一份 exe 下到 `client\` 里（日志 `local=none => download`），这是既有行为，不是新 bug。
'@
[IO.File]::AppendAllText($doc, $sec, (New-Object Text.UTF8Encoding($false)))

$todo = 'D:\G22_PROJECT_MEMORY\09_待办与后续计划.md'
$block = @'

## 2026-12-03 启动器收尾（1.2.75 已发布）

- 已完成：不自降级保护（本地 exe 更大时保留本地；`server.txt` 的 `force_self_update=1` 可强制覆盖）、首装弹窗改为推荐离线整包。
- 已交付待用户分发：`D:\g22\_dist\20261203\` 四个分卷 + `SHA256SUMS.txt` + `安装说明.txt`（合计 10.13GB，解压即用，文件齐了启动器零下载）。
- 下一步候选（按价值）：① 清理 MainForm.cs 死代码（AdHider/KillAdBalloons/BlockAdHosts/ApplyNpsAdPatch/DisableNpsModule/StartVcConnWatch 系列/BOARD_PATCH_PAYLOAD），纯减体积与降维护成本；② `EnsureServerListPatched`/`EnsureLoginScenePatch` 空转删掉；③ 荣耀榜口径待用户确认（累计等级/当前等级/财富/探险，TOP10，排除"洛奇管理"）。
'@
[IO.File]::AppendAllText($todo, $block, (New-Object Text.UTF8Encoding($false)))
Write-Output ('doc=' + (Get-Item -LiteralPath $doc).Length + ' todo=' + (Get-Item -LiteralPath $todo).Length)
