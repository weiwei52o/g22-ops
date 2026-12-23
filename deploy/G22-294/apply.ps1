#requires -Version 7.0
<#
  G22-294  apply —— 把 stage\ 落到正式环境（可逆）
  ---------------------------------------------------------------
  用法：
    pwsh -File apply.ps1 -DryRun                 # 干跑：只报将改什么
    pwsh -File apply.ps1 -Variant posOnly        # 只恢复 _xinshou 位置，不动脚本菜单
    pwsh -File apply.ps1                         # 推荐态：位置 + 福利菜单关闭

  安全规则：
    1) 逐文件核对「当前 SHA256 == CSV 改前 SHA256」才写；已是改后态则跳过；
       第三种状态（别人又改过）一律拒绝，不覆盖。
    2) 只写 CSV 列出的 4 个（或 posOnly 的 2 个）文件，不触碰其它任何文件。
    3) 不启停任何服务、不连数据库、不动玩家数据。
#>
param(
  [string]$ProdRoot = 'D:\G22_CENTER\01_Server\Production',
  [string]$PkgRoot  = $PSScriptRoot,
  [ValidateSet('recommended','posOnly')][string]$Variant = 'recommended',
  [switch]$DryRun
)
$ErrorActionPreference = 'Stop'

$csv = Join-Path $PkgRoot 'SHA256-改前改后.csv'
if (-not (Test-Path -LiteralPath $csv)) { throw "缺少清单: $csv" }
$rows = Import-Csv -LiteralPath $csv

if ($Variant -eq 'posOnly') {
  $rows = $rows | Where-Object { $_.相对路径 -like '*data\db\NPC.xml' }
}

Write-Host "==== G22-294 apply  |  变体: $Variant  |  模式: $(if($DryRun){'DryRun'}else{'实写'}) ===="
$toWrite = @(); $skipped = @(); $conflict = @()

foreach ($r in $rows) {
  $prod = Join-Path $ProdRoot ($r.端 + '\' + $r.相对路径)
  if (-not (Test-Path -LiteralPath $prod)) { $conflict += "$prod 不存在"; continue }
  $cur = (Get-FileHash -LiteralPath $prod -Algorithm SHA256).Hash
  if ($cur -eq $r.改后SHA256) { $skipped += "$($r.端) $($r.相对路径)（已是改后态）"; continue }
  if ($cur -ne $r.改前SHA256) { $conflict += "$($r.端) $($r.相对路径)（当前 $($cur.Substring(0,16))… 既非改前也非改后）"; continue }
  $toWrite += $r
}

Write-Host "`n-- 计划写入 $($toWrite.Count) 个 --"
$toWrite | ForEach-Object { Write-Host ("   {0,-20} {1,-42} {2} B -> {3} B" -f $_.端, $_.相对路径, $_.改前字节, $_.改后字节) }
if ($skipped.Count)  { Write-Host "`n-- 跳过 $($skipped.Count) 个（已应用） --"; $skipped | ForEach-Object { Write-Host "   $_" } }
if ($conflict.Count) { Write-Host "`n-- 冲突 $($conflict.Count) 个 --"; $conflict | ForEach-Object { Write-Host "   $_" } }

if ($conflict.Count -gt 0) { Write-Host "`n存在冲突，整批中止（未写任何文件）。请人工核对后再决定。"; exit 2 }
if ($DryRun) { Write-Host "`nDryRun：未写任何文件。"; exit 0 }
if ($toWrite.Count -eq 0) { Write-Host "`n无需写入（全部已是改后态）。"; exit 0 }

# 服务运行守卫（G22-294-A 增加）：进程在跑时禁止写入，避免「文件已改但进程未生效」的半状态
$running = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -in @('GameServer(x64)','ClientD') }
if ($running) {
  Write-Host "`n检测到服务端进程在运行，拒绝写入："
  $running | ForEach-Object { Write-Host ("   {0} (PID {1})" -f $_.ProcessName, $_.Id) }
  Write-Host "请先用 09_停止全部服务端.bat 停服，再执行 apply。"
  exit 3
}

foreach ($r in $toWrite) {
  $src = Join-Path $PkgRoot ('stage\' + $r.端 + '\' + [IO.Path]::GetFileName($r.相对路径))
  $prod = Join-Path $ProdRoot ($r.端 + '\' + $r.相对路径)
  Copy-Item -LiteralPath $src -Destination $prod -Force
  $after = (Get-FileHash -LiteralPath $prod -Algorithm SHA256).Hash
  if ($after -ne $r.改后SHA256) { throw "写入后哈希不符: $prod  期望 $($r.改后SHA256)  实际 $after" }
  Write-Host ("已写 {0,-20} {1}  {2}" -f $r.端, $r.相对路径, $after.Substring(0,16))
}

Write-Host "`napply 完成：$($toWrite.Count) 个文件已落正式环境。请执行 verify.ps1 复核。"
Write-Host "提示：NPC/脚本在进程启动时载入，需重启 GameServer 才生效；本轮不启停，等维护窗口。"
