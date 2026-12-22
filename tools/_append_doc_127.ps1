$ErrorActionPreference = 'Continue'
$doc = 'D:\g20s2\docs\G20魔改知识档案.md'
$sec = @'

## 启动器 1.2.77：清死代码 + 版本号防降级 + 体积补齐（2026-12-03）

**1) 删掉的死代码（共 11 个函数 + 4 处调用点，7351 行 → 6907 行）**
`KillAdBalloons`、`HideAdBalloons`、`AdHider`（广告气球监控，国服无效）、`BlockAdHosts`、`ApplyNpsAdPatch`、`DisableNpsModule`（NPS 广告补丁/hosts 注入那套，未接线）、`StartVcConnWatch`、`VcUploadLoop`、`StartVcHttpProbe`（视聊探针，指向不存在的 18080）、`EnsureServerListPatched`、`EnsureLoginScenePatch`（找 241_to_242/243_full/300_to_301 三个不存在的 pack，纯空转）。
保留在跑的东西：`AdHookInject`（注入 AdHook32 拦 NexonAD 窗口）、`AdProbe`（诊断上报）、`EnsureUrlsXmlPatched`、`EnsurePackIntegrity`、`CleanClientJunk`、`CleanAdHosts`、`EnsureClientPatches`、`EnsureLooseFeatures`、`DumpClientInfo`。
遗留未用字段（只产生编译警告，不影响）：`g_adClosed`、`g_adMoveMode`、`BOARD_PATCH_PAYLOAD`。

**2) 防降级从"比体积"改成"比版本号"**
- `Properties\AssemblyInfo.cs` 增加 `AssemblyFileVersion("1.2.77.0")`；启动器读自己的 `FileVersionInfo.FileVersion`，和线上 `version.txt` 用 `CompareVer` 比，本地大就保留本地（日志 `sync: G22Launcher.exe 本地版本=… 线上=… => 保留本地（不降级）`）。
- 本地 exe 没有版本信息（1.2.76 及以前）时按线上更新，不再因为"本地体积大"卡住。
- **发版规则（以后每次必做）**：改 `AssemblyInfo.cs` 的 `AssemblyFileVersion` 为本次版本号，否则版本比对失效。

**3) 为什么这版 exe 是 4,180,000 字节**
1.2.76 的体积（4,169,728）大于新构建（4,162,560），而 1.2.76 客户端的防降级规则只认体积，会拒绝更新 → 在 exe 尾部追加 17,440 字节 ASCII 填充（`[G22Launcher-pad]` 重复标记，PE 加载忽略尾部数据），把体积顶到 4,180,000，让老客户端按"远端更大"正常升级。实测补齐后 exe 正常启动、日志正常。
- 曾试过在 `server.txt` 加 `force_self_update=1` 解除限制，但同步是按字母序，`G22Launcher.exe`（G）排在 `server.txt`（s）前面，第一轮读到的还是旧 server.txt，开关不生效 → 该方案作废，server.txt 已还原成原始 720B（sha `ee0cf5a8…`，清单同步改回）。

**发布**：`G22Launcher.exe` 4,180,000B / sha256 `64f9fe38aeb9c14f3f0c05e385b8859fded2a0ad15a0f61fa2105350cd4bea17`，`updates\` 两处同值；清单 `G22Launcher.exe`、`root/G22Launcher.exe`、`server.txt` 三条同步；`version.txt`=1.2.77；sig 重签双校验 True。

**测试**：临时目录放 1.2.76（4,168,704）跑一轮 → `sync: G22Launcher.exe local=4168704 want=4180000 => download` 并落地 pending，升级链路通；补齐后的 exe 独立启动有正常日志；编译 4 个警告（3 个未用字段 + 1 个历史 lblStatus）。
'@
[IO.File]::AppendAllText($doc, $sec, (New-Object Text.UTF8Encoding($false)))
Write-Output ('doc=' + (Get-Item -LiteralPath $doc).Length)
