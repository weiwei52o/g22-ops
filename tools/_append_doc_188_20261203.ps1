$ErrorActionPreference='Stop'
$doc='D:\g20s2\docs\G20魔改知识档案.md'
$text=@'

---

## 53) 1.2.86 删掉 470_SQ.pack 清单行会导致玩家「游戏打不开」（2026-12-03，结论待进一步确认）

**现象**：1.2.86 只是把 `package/470_SQ.pack` 一行从 `files.txt` 删掉（1640→1639 行）并重签，同步本身成功（`done failed=0 of 1636`、`version.dat written: 1.2.86`、状态显示「可以开始游戏」），但用户点开始游戏没反应，游戏起不来。
**处理**：用 `files.txt.bak_packline_20261203_195755` 覆盖回 1640 行（含该包行），版本 1.2.87 重签 → 用户确认「可以进游戏了」。
**推断（INFERRED，未在源码里坐实）**：启动器把「`package\` 下的包在清单里找不到」判为客户端不完整/未知状态，`readyToPlay` 不成立，`DoLaunch` 直接 return（日志里应出现 `DoLaunch enter readyToPlay=false`，但该次日志未抓到）。**所以：以后调整包清单，只能改体积/哈希，不能把 `package/*.pack` 整行删掉。**
**配套动作**：为让玩家真正吃到发色修复，1.2.88 把打补丁的整包（427013008B / `c2afc83b…`）推到 `web\updates\package\470_SQ.pack`，清单该行同步改为新体积+新哈希，版本 1.2.88。玩家下次启动会重下 427MB 一次，之后体积一致就不会再下。
**回滚**：`updates\package\470_SQ.pack.orig_20261203_201523`（原版 427015722B）+ `files.txt.bak_pushpack_20261203_201523`，再 `签名更新清单.ps1 -Version 1.2.87`。

_（记录时间：__STAMP__，对应台账 CHG-20261203-047 / 048）_
'@
$text=$text.Replace('__STAMP__',(Get-Date -Format 'yyyy-MM-dd HH:mm'))
$enc=New-Object System.Text.UTF8Encoding($true)
[IO.File]::AppendAllText($doc,$text,$enc)
Write-Output ('档案大小: ' + (Get-Item -LiteralPath $doc).Length + 'B')
