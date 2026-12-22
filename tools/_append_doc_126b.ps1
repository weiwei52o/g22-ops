$ErrorActionPreference = 'Continue'
$doc = 'D:\g20s2\docs\G20魔改知识档案.md'
$sec = @'

## 启动器 1.2.76：客户端目录不再出现 `_g20_trash`（2026-12-03）

**背景**：镜像清理（`MirrorSweep`）把"客户端里存在、但服务端清单没有"的文件删掉时，会先搬到 `client\_g20_trash\mirror_<时间>\` 当回收站，所以玩家客户端根目录一直挂着个 `_g20_trash` 文件夹，越攒越大，还容易被当成垃圾。

**改动**
1. 回收站搬到系统用户目录：`%LOCALAPPDATA%\G22Launcher\trash\mirror_<时间>`，客户端目录里不再生。
2. 老玩家的 `client\_g20_trash` 在下次清理时整体搬到 `trash\legacy_<时间>` 并删掉原目录（`MigrateLegacyTrash`）。
3. 新增 `PruneTrash`：回收站里超过 14 天的自动删；总量超 1GB 时删最旧的一份。
4. 状态栏文案由"原件在 _g20_trash"改为"原件在系统临时目录的回收站里"。

**发布**：exe 4,169,728B / sha256 `7c2e3dac6b84d83dd6b68259c5524db5b3757475f29e19a8d8300e00f41a6f05`；`updates\` 两处同值；清单两条同步改写并重签；`version.txt`=1.2.76，线上实测 200。

**测试**：编译通过（1 个历史警告）；线上 version/exe 体积一致。回收站迁移属清理阶段逻辑（需整轮同步后触发），本轮未做端到端实跑，标 UNKNOWN，等玩家下一轮清理日志里出现 `legacy trash migrated ->` 即确认。
'@
[IO.File]::AppendAllText($doc, $sec, (New-Object Text.UTF8Encoding($false)))
Write-Output ('doc=' + (Get-Item -LiteralPath $doc).Length)
