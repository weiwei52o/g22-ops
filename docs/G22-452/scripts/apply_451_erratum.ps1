# G22-452 步骤：G22-451 回执勘误（追加不覆盖）
# 只追加文本，不改动原文任何字节；用“追加后前 N 字节哈希 == 追加前哈希”做零改动证明
param(
  [string]$Prev451 = 'D:\G22_CENTER\07_Deploy\G22-451',
  [string]$Root    = 'D:\G22_CENTER\07_Deploy\G22-452'
)
$ErrorActionPreference = 'Stop'
$enc = New-Object System.Text.UTF8Encoding($false)

# ---------- 1) REPORT.md 追加勘误段 ----------
$reportPath = Join-Path $Prev451 'REPORT.md'
$oldBytes = [IO.File]::ReadAllBytes($reportPath)
$oldHash  = (Get-FileHash -LiteralPath $reportPath -Algorithm SHA256).Hash
$oldLen   = $oldBytes.Length

$block = @'

---

> **勘误（G22-452）**：本节（§9）中"GitHub Public 只读镜像：同步至 `59fe840`""三端一致性（selfcheck 实测）：`HEAD = origin/main = github/main = 59fe840`"，以及 `CHECK.log` 里 `GIT RECEIPT` 段的"回执基准 `b5b9f7d` / 三端一致 `b5b9f7d`"，都属于**当时**（各自提交存在时）的实测记录，**不是** G22-451 的最终提交状态。原文保留未改（追加不覆盖）。
>
> - **历史检查结果**：`check.ps1` PASS=49 最后一次执行于 `59fe840`；`selfcheck.ps1` PASS=18 最后一次执行于 `b5b9f7d`。`801ae2d` 只追加了 `CHECK.log`，**未重跑双检**。
> - **最终提交结果**：以轻量 tag `g22-452-final` 指向的提交为准，现场取值 `git -C D:\G22_CENTER\04_Repository\g22-ops rev-parse g22-452-final`。三端一致性由 G22-452 的 `selfcheck.ps1` **在最终提交上**实测，记录见 `D:\G22_CENTER\07_Deploy\G22-452\CHECK.log`。
> - **提交链（历史）**：`ed3ef71`（交付）→ `59fe840`（补 CHECK.log）→ `b5b9f7d`（回填回执 + 重算 SHA256SUMS）→ `801ae2d`（CHECK.log 追加 GIT RECEIPT）；G22-452 在其后再追加勘误提交，未使用 `force`、未改写历史。
> - **依据与逐条对照**：`D:\G22_CENTER\07_Deploy\G22-452\GIT_RECEIPT_CORRECTION.md`（含修改前后哈希）。
'@
$blockBytes = $enc.GetBytes($block)
[IO.File]::WriteAllBytes($reportPath, ($oldBytes + $blockBytes))
$newBytes = [IO.File]::ReadAllBytes($reportPath)
$head = New-Object byte[] $oldLen
[Array]::Copy($newBytes, 0, $head, 0, $oldLen)
$stream = New-Object System.IO.MemoryStream(,$head)
$headHash = ([BitConverter]::ToString(([System.Security.Cryptography.SHA256]::Create()).ComputeHash($stream))).Replace('-','')
$stream.Dispose()
"REPORT.md 追加完成：旧 {0} B -> 新 {1} B；前 {0} 字节哈希 == 旧哈希 ? {2}" -f $oldLen, $newBytes.Length, ($headHash -eq $oldHash)
"  旧 sha256 = $oldHash"
"  新 sha256 = " + (Get-FileHash -LiteralPath $reportPath -Algorithm SHA256).Hash

# ---------- 2) CHECK.log 追加回执勘误段 ----------
$logPath = Join-Path $Prev451 'CHECK.log'
$oldB2 = [IO.File]::ReadAllBytes($logPath)
$oldH2 = (Get-FileHash -LiteralPath $logPath -Algorithm SHA256).Hash
$oldL2 = $oldB2.Length

$block2 = @'

==============================================================
RECEIPT CORRECTION (G22-452)  2026-12-28
==============================================================
问题      : 上方 GIT RECEIPT 段的「回执基准 b5b9f7d / 三端一致 = b5b9f7d」已被后继提交取代（b5b9f7d -> 801ae2d -> G22-452 勘误提交）
历史结果  : 本文件中的 check PASS=49 最后一次执行于 59fe840；selfcheck PASS=18 最后一次执行于 b5b9f7d —— 均属历史检查结果
最终结果  : 以 tag g22-452-final 指向的提交为准（git rev-parse g22-452-final 现场取值）；三端一致性由 G22-452 selfcheck 在最终提交上实测
原文处理  : 上方 GIT RECEIPT 段原文保留未改（追加不覆盖）；前后哈希与逐条对照见 07_Deploy\G22-452\GIT_RECEIPT_CORRECTION.md
生产状态  : 本轮（G22-452）未做任何 ACL 写操作、未启停服务、未执行 BAT、未解绑云盘、未恢复 ZIP
'@
$b2 = $enc.GetBytes($block2)
[IO.File]::WriteAllBytes($logPath, ($oldB2 + $b2))
$newB2 = [IO.File]::ReadAllBytes($logPath)
$head2 = New-Object byte[] $oldL2
[Array]::Copy($newB2, 0, $head2, 0, $oldL2)
$s2 = New-Object System.IO.MemoryStream(,$head2)
$h2 = ([BitConverter]::ToString(([System.Security.Cryptography.SHA256]::Create()).ComputeHash($s2))).Replace('-','')
$s2.Dispose()
"CHECK.log 追加完成：旧 {0} B -> 新 {1} B；前缀哈希一致 ? {2}" -f $oldL2, $newB2.Length, ($h2 -eq $oldH2)
"  旧 sha256 = $oldH2"
"  新 sha256 = " + (Get-FileHash -LiteralPath $logPath -Algorithm SHA256).Hash

# ---------- 3) 记录前后哈希 ----------
$rec = @(
  ("REPORT.md|{0}|{1}|{2}|{3}" -f $oldLen,$oldHash,$newBytes.Length,(Get-FileHash -LiteralPath $reportPath -Algorithm SHA256).Hash),
  ("CHECK.log|{0}|{1}|{2}|{3}" -f $oldL2,$oldH2,$newB2.Length,(Get-FileHash -LiteralPath $logPath -Algorithm SHA256).Hash)
)
$recPath = Join-Path $Root 'work\g22451_erratum_hashes.csv'
$rec | Set-Content -LiteralPath $recPath -Encoding UTF8
"`n记录写入 $recPath"
Get-Content -LiteralPath $recPath -Encoding UTF8
