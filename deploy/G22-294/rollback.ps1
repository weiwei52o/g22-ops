#requires -Version 7.0
<#
  G22-294  rollback —— 把 backup\ 回滚到正式环境（严格可逆）
  ---------------------------------------------------------------
  用法：
    pwsh -File rollback.ps1 -DryRun
    pwsh -File rollback.ps1

  安全规则（比普通回滚更严）：
    1) 只回滚「当前 SHA256 == CSV 改后 SHA256」的文件。
    2) 当前已是改前态 → 跳过（无需回滚）。
    3) 第三种状态（别人在此之后又改过）→ 整批拒绝，绝不覆盖别人的改动。
    4) 回滚后再核对哈希必须等于 CSV 改前 SHA256。
#>
param(
  [string]$ProdRoot = 'D:\G22_CENTER\01_Server\Production',
  [string]$PkgRoot  = $PSScriptRoot,
  [switch]$DryRun
)
$ErrorActionPreference = 'Stop'

$csv = Join-Path $PkgRoot 'SHA256-改前改后.csv'
if (-not (Test-Path -LiteralPath $csv)) { throw "缺少清单: $csv" }
$rows = Import-Csv -LiteralPath $csv

Write-Host "==== G22-294 rollback  |  模式: $(if($DryRun){'DryRun'}else{'实写'}) ===="
$todo = @(); $skip = @(); $bad = @()

foreach ($r in $rows) {
  $prod = Join-Path $ProdRoot ($r.端 + '\' + $r.相对路径)
  if (-not (Test-Path -LiteralPath $prod)) { $bad += "$prod 不存在"; continue }
  $cur = (Get-FileHash -LiteralPath $prod -Algorithm SHA256).Hash
  if ($cur -eq $r.改前SHA256) { $skip += "$($r.端) $($r.相对路径)（已是改前态）"; continue }
  if ($cur -eq $r.改后SHA256) { $todo += $r; continue }
  $bad += "$($r.端) $($r.相对路径)（第三种状态 $($cur.Substring(0,16))…）"
}

Write-Host "`n-- 待回滚 $($todo.Count) 个 --"
$todo | ForEach-Object { Write-Host ("   {0,-20} {1}" -f $_.端, $_.相对路径) }
if ($skip.Count) { Write-Host "`n-- 跳过 $($skip.Count) 个 --"; $skip | ForEach-Object { Write-Host "   $_" } }
if ($bad.Count)  { Write-Host "`n-- 拒绝 $($bad.Count) 个 --";  $bad  | ForEach-Object { Write-Host "   $_" } }

if ($bad.Count -gt 0) { Write-Host "`n存在第三种状态，整批中止，未覆盖任何文件。请人工核对。"; exit 2 }
if ($DryRun) { Write-Host "`nDryRun：未写任何文件。"; exit 0 }
if ($todo.Count -eq 0) { Write-Host "`n无需回滚（全部已是改前态）。"; exit 0 }

# 服务运行守卫（G22-294-A 增加）：进程在跑时禁止回滚写入，避免「文件已还原但进程仍用旧内存」的误判
$running = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -in @('GameServer(x64)','ClientD') }
if ($running) {
  Write-Host "`n检测到服务端进程在运行，拒绝回滚写入："
  $running | ForEach-Object { Write-Host ("   {0} (PID {1})" -f $_.ProcessName, $_.Id) }
  Write-Host "请先用 09_停止全部服务端.bat 停服，再执行 rollback。"
  exit 3
}

foreach ($r in $todo) {
  $bak  = Join-Path $PkgRoot ('backup\' + $r.端 + '\' + [IO.Path]::GetFileName($r.相对路径))
  $prod = Join-Path $ProdRoot ($r.端 + '\' + $r.相对路径)
  Copy-Item -LiteralPath $bak -Destination $prod -Force
  $after = (Get-FileHash -LiteralPath $prod -Algorithm SHA256).Hash
  if ($after -ne $r.改前SHA256) { throw "回滚后哈希不符: $prod  期望 $($r.改前SHA256)  实际 $after" }
  Write-Host ("已回滚 {0,-20} {1}  {2}" -f $r.端, $r.相对路径, $after.Substring(0,16))
}

Write-Host "`nrollback 完成：$($todo.Count) 个文件已还原为改前态。请执行 verify.ps1 复核（应全部显示「改前」）。"
