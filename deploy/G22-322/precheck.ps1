# G22-322 precheck：只读核对（不动任何字节）
param([string]$Root = 'D:\G22_CENTER')
$ErrorActionPreference = 'Stop'
$dep = "$Root\07_Deploy\G22-322"
$man = Import-Csv "$dep\MANIFEST.csv" -Encoding UTF8
$fail = 0

Write-Host '== 服务端四文件 =='
foreach ($r in $man) {
  $h = (Get-FileHash -LiteralPath $r.部署目标 -Algorithm SHA256).Hash
  $s = if ($h -eq $r.改前SHA256) { '改前状态' } elseif ($h -eq $r.改后SHA256) { '改后状态（已部署）' } else { '未知状态' }
  if ($s -eq '未知状态') { $fail++ }
  Write-Host ("  {0,-6}{1,-12} {2} {3}" -f $r.服, $r.文件, $h.Substring(0,12), $s)
}
Write-Host '== staged / 备份 =='
foreach ($r in $man) {
  $hs = (Get-FileHash -LiteralPath $r.staged -Algorithm SHA256).Hash
  $hb = if (Test-Path $r.备份路径) { (Get-FileHash -LiteralPath $r.备份路径 -Algorithm SHA256).Hash } else { 'MISSING' }
  if ($hs -ne $r.改后SHA256) { $fail++; Write-Host "  staged 异常: $($r.staged)" }
  if ($hb -ne $r.改前SHA256) { $fail++; Write-Host "  备份异常: $($r.备份路径)" }
}
Write-Host ("  staged/备份检查完成，异常 {0} 项" -f $fail)
Write-Host '== 客户端 =='
& py "$dep\client_patch.py" precheck
if ($LASTEXITCODE -ne 0) { $fail++ }
Write-Host '== 服务进程 =='
$proc = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'GameServer|Coordinator|LoginServer|NpcClient' }
if ($proc) { $proc | Select-Object ProcessName, Id | Format-Table -AutoSize | Out-String | Write-Host } else { Write-Host '  当前无服务端进程（部署前需处于停服状态）' }
Write-Host ("PRECHECK {0}" -f ($(if ($fail -eq 0) { 'PASS' } else { "FAIL($fail)" })))
exit $(if ($fail -eq 0) { 0 } else { 1 })
