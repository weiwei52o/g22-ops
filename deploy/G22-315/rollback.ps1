# G22-315 rollback：用备份把十个文件还原到改前状态，并校验 SHA256
param(
  [string]$Root = 'D:\G22_CENTER'
)
$ErrorActionPreference = 'Stop'
$deploy = "$Root\07_Deploy\G22-315"
$bases = @{
  CH1   = "$Root\01_Server\Production\GameServer64_ch1\data\script\FieldQuest"
  HOUSE = "$Root\01_Server\Production\GameServer64_house\data\script\FieldQuest"
}
$man = Import-Csv "$deploy\MANIFEST.csv"

$proc = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'GameServer|Coordinator|LoginServer|NpcClient' }
if ($proc) { $proc | Select-Object ProcessName, Id | Format-Table -AutoSize | Out-String | Write-Host; throw '游戏服务仍在运行：请先停服再回滚（禁止热替换）' }

Write-Host '== 还原 =='
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$log = New-Object System.Collections.Generic.List[string]
foreach ($r in $man) {
  if (-not (Test-Path -LiteralPath $r.备份路径)) { throw "备份缺失: $($r.备份路径)" }
  $hb = (Get-FileHash -LiteralPath $r.备份路径 -Algorithm SHA256).Hash
  if ($hb -ne $r.改前SHA256) { throw "备份哈希不符，拒绝回滚: $($r.备份路径)" }
  Copy-Item -LiteralPath $r.备份路径 -Destination (Join-Path $bases[$r.服] $r.文件) -Force
  $log.Add(('rollback {0} {1} -> {2}' -f $r.服, $r.文件, $r.改前SHA256))
  Write-Host ('已还原 {0} {1}' -f $r.服, $r.文件)
}

Write-Host '== 复核 =='
$fail = @()
foreach ($r in $man) {
  $p = Join-Path $bases[$r.服] $r.文件
  $h = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
  if ($h -ne $r.改前SHA256) { $fail += "$($r.服) $($r.文件) 实际=$h" }
}
if ($fail.Count) { $fail | Write-Host; throw '回滚后哈希不符' }
$log | Add-Content -LiteralPath "$deploy\rollback_$stamp.log" -Encoding utf8
Write-Host '回滚完成：10 个文件已回到改前哈希'
