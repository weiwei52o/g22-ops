# G22-315 apply：远古银币 ID 笔误修复（40010042 -> 40000042）
# 用途：维护窗口内、正式服务已停服后，把 07_Deploy\G22-315\staged 下的十个已改文件落到 CH1 / HOUSE
# 安全门：检测到 GameServer / Coordinator / LoginServer / NpcClient 进程即拒绝执行（禁止热替换运行中的脚本）
param(
  [string]$Root = 'D:\G22_CENTER',
  [switch]$AllowRunning
)
$ErrorActionPreference = 'Stop'
$deploy = "$Root\07_Deploy\G22-315"
$staged = "$deploy\staged"
$bases = @{
  CH1   = "$Root\01_Server\Production\GameServer64_ch1\data\script\FieldQuest"
  HOUSE = "$Root\01_Server\Production\GameServer64_house\data\script\FieldQuest"
}
$man = Import-Csv "$deploy\MANIFEST.csv"

Write-Host '== [1/5] 服务进程门禁 =='
$proc = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'GameServer|Coordinator|LoginServer|NpcClient' }
if ($proc -and -not $AllowRunning) {
  $proc | Select-Object ProcessName, Id | Format-Table -AutoSize | Out-String | Write-Host
  throw '检测到游戏服务进程仍在运行：请先按编号 bat 正常停服，再执行 apply（禁止热替换运行中的核心脚本）'
}
if ($proc) { Write-Host ('[警告] -AllowRunning 已显式指定，进程仍在运行：' + (($proc.ProcessName | Sort-Object -Unique) -join ',')) }
else { Write-Host '无游戏服务进程，门禁通过' }

Write-Host '== [2/5] 改前哈希核对（必须等于 MANIFEST 改前SHA256） =='
$bad = @()
foreach ($r in $man) {
  $p = Join-Path $bases[$r.服] $r.文件
  if (-not (Test-Path -LiteralPath $p)) { $bad += "缺失: $p"; continue }
  $h = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
  if ($h -ne $r.改前SHA256) { $bad += "哈希不符: $($r.服) $($r.文件) 实际=$h 期望=$($r.改前SHA256)" }
}
if ($bad.Count) { $bad | Write-Host; throw '改前状态与 MANIFEST 不一致，已中止（不做任何写入）' }
Write-Host ('10 个文件改前哈希全部一致')

Write-Host '== [3/5] 备份可用性核对 =='
foreach ($r in $man) {
  if (-not (Test-Path -LiteralPath $r.备份路径)) { throw "备份缺失: $($r.备份路径)" }
  $hb = (Get-FileHash -LiteralPath $r.备份路径 -Algorithm SHA256).Hash
  if ($hb -ne $r.改前SHA256) { throw "备份哈希不符: $($r.备份路径)" }
}
Write-Host '备份齐全且哈希可验证'

Write-Host '== [4/5] 落盘（等长原地覆盖） =='
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$log = New-Object System.Collections.Generic.List[string]
foreach ($r in $man) {
  $src = Join-Path $staged (Join-Path $r.服 $r.文件)
  $dst = Join-Path $bases[$r.服] $r.文件
  if ((Get-Item -LiteralPath $src).Length -ne (Get-Item -LiteralPath $dst).Length) { throw "长度不一致，拒绝覆盖: $($r.文件)" }
  Copy-Item -LiteralPath $src -Destination $dst -Force
  $log.Add(('{0} {1} {2} -> {3}' -f $r.服, $r.文件, $r.改前SHA256, $r.改后SHA256))
  Write-Host ('已替换 {0} {1}' -f $r.服, $r.文件)
}

Write-Host '== [5/5] 改后哈希复核 =='
$fail = @()
foreach ($r in $man) {
  $p = Join-Path $bases[$r.服] $r.文件
  $h = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
  if ($h -ne $r.改后SHA256) { $fail += "哈希不符: $($r.服) $($r.文件) 实际=$h 期望=$($r.改后SHA256)" }
}
if ($fail.Count) { $fail | Write-Host; throw '改后哈希不符，请立即执行 rollback.ps1' }
$log | Add-Content -LiteralPath "$deploy\apply_$stamp.log" -Encoding utf8
Write-Host 'apply 完成：10 个文件哈希与 MANIFEST 改后值全部一致'
Write-Host ("日志: $deploy\apply_$stamp.log")
