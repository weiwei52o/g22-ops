# G22-357 rollback.ps1 —— 回到改前状态
# 用法：pwsh -NoProfile -File rollback.ps1                       （both：ch1 + house）
#       pwsh -NoProfile -File rollback.ps1 -Env ch1              （只处理该服）
#       pwsh -NoProfile -File rollback.ps1 -Source 'D:\...\apply_backup_20261225_xxxxxx'
#       pwsh -NoProfile -File rollback.ps1 -DryRun               （只判定不动文件）
# G22-357D 补强：
#   · 环境范围与 apply 对齐：both / ch1 / house；单服回滚只处理该服 3 个目标，
#     不因另一服没有备份而误判失败（另一服的文件根本不在本次清单内）；
#   · 回滚前检查目标文件与备份文件完整性：备份哈希必须等于登记 before_sha，
#     备份不是改前件一律拒绝（不拿可疑备份覆盖生产）；
#   · 只有「当前哈希 = 登记改后哈希」才允许回滚；已是改前哈希的跳过并计为已就位；
#   · 第三种哈希拒绝覆盖，保留人工调查；不删除、不改名任何文件；
#   · 回滚后逐文件验证改前哈希，失败即计为失败并保现场。
# G22-357F 补强：生产路径保护——-BaseDir / -Root 非默认值时需显式 -AllowCustomPath（沙箱测试用）。
# 退出码：0=全部就位/已回滚；1=存在拒绝项（需人工调查）；4=参数/登记表不合法
param(
  [ValidateSet('ch1','house','both')][string]$Env = 'both',
  [string]$Source,
  [string]$BaseDir = 'D:\G22_CENTER\01_Server\Production',
  [string]$Root    = $PSScriptRoot,
  [string]$OrigDir = 'D:\G22_CENTER\03_Project_Memory\_backups\20261225_G22-357',
  [switch]$DryRun,
  [switch]$AllowCustomPath
)
$ErrorActionPreference = 'Stop'

# G22-357F：生产路径保护（-BaseDir / -Root 非默认值时必须显式 -AllowCustomPath，沙箱测试用）
$DefaultBase = 'D:\G22_CENTER\01_Server\Production'
function Normalize-Dir([string]$p) {
  try { [IO.Path]::GetFullPath($p).TrimEnd('\').ToLowerInvariant() } catch { $p.TrimEnd('\').ToLowerInvariant() }
}
$baseIsDefault = (Normalize-Dir $BaseDir) -eq (Normalize-Dir $DefaultBase)
$rootIsDefault = (Normalize-Dir $Root) -eq (Normalize-Dir $PSScriptRoot)
if ((-not $baseIsDefault -or -not $rootIsDefault) -and -not $AllowCustomPath) {
  Write-Host 'rollback: FAIL 目标路径不是默认生产路径，已拒绝执行（未改动任何文件）'
  Write-Host "  - BaseDir = $BaseDir"
  Write-Host "  - 默认值   = $DefaultBase"
  Write-Host "  - Root     = $Root"
  Write-Host "  - 默认值   = $PSScriptRoot"
  Write-Host '  说明：改路径只用于沙箱测试，必须显式带 -AllowCustomPath 才允许。'
  exit 4
}
$pathNote = if ($baseIsDefault -and $rootIsDefault) { '默认生产路径' } else { '自定义路径（-AllowCustomPath 已确认，沙箱/测试）' }
Write-Host "生效路径：BaseDir=$BaseDir；Root=$Root；$pathNote"

function Get-Sha256([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }

$allowRel = @(
  'Zhengzong\castlenpc\tailormgr.mint',
  'Zhengzong\itemnpc\effecttool.mint',
  'Zhengzong\xinshou.mint'
)
$envDirMap = @{ 'ch1' = 'GameServer64_ch1'; 'house' = 'GameServer64_house' }

if (-not (Test-Path -LiteralPath $Root)) { Write-Host "rollback: FAIL 部署根不存在 $Root"; exit 4 }
$csvPath = Join-Path $Root 'staged_sha256.csv'
if (-not (Test-Path -LiteralPath $csvPath)) { Write-Host "rollback: FAIL 缺登记表 $csvPath"; exit 4 }

$all = @(Import-Csv -LiteralPath $csvPath)
if ($all.Count -eq 0) { Write-Host 'rollback: FAIL 登记表为空'; exit 4 }
if ($all.Count -gt 6) { Write-Host "rollback: FAIL 登记表行数 $($all.Count) 超过六文件范围上限 6"; exit 4 }
$badEnv = @($all | Where-Object { $envDirMap.Keys -notcontains $_.env })
if ($badEnv.Count -gt 0) { Write-Host 'rollback: FAIL 登记表含非法 env'; $badEnv | ForEach-Object { Write-Host "  - $($_.env)" }; exit 4 }
$rows = @($all | Where-Object { $Env -eq 'both' -or $_.env -eq $Env })
if ($rows.Count -eq 0) { Write-Host "rollback: FAIL 登记表中没有 env=$Env 的行"; exit 4 }
$expectRows = if ($Env -eq 'both') { 6 } else { $allowRel.Count }
if ($rows.Count -ne $expectRows) {
  Write-Host "rollback: FAIL env=$Env 的目标数 $($rows.Count) ≠ 期望 $expectRows（both=2 侧×3；单服=该服 3 个）"
  exit 4
}
$badRel = @($rows | Where-Object { $allowRel -notcontains $_.rel })
if ($badRel.Count -gt 0) { Write-Host 'rollback: FAIL 登记表含超出本次范围的行'; $badRel | ForEach-Object { Write-Host "  - $($_.env) $($_.rel)" }; exit 4 }
$dup = $rows | Group-Object { "$($_.env)|$($_.rel)" } | Where-Object { $_.Count -gt 1 }
if ($dup) { Write-Host 'rollback: FAIL 登记表存在重复目标'; $dup | ForEach-Object { Write-Host "  - $($_.Name)" }; exit 4 }

if (-not $Source) {
  $Source = Get-ChildItem -LiteralPath $Root -Directory -Filter 'apply_backup_*' -ErrorAction SilentlyContinue |
            Sort-Object Name -Descending | Select-Object -First 1 -ExpandProperty FullName
  if (-not $Source) { $Source = $OrigDir }
}
if (-not (Test-Path -LiteralPath $Source)) { Write-Host "rollback: FAIL 回滚来源不存在 $Source"; exit 4 }
Write-Host "回滚来源：$Source"
Write-Host "环境范围：$Env（本次 $($rows.Count) 个目标）"

$done = @(); $refused = @(); $skipped = @(); $missing = @()
foreach ($r in $rows) {
  $live = Join-Path $BaseDir ($envDirMap[$r.env] + '\data\script\' + $r.rel)
  $src  = Join-Path $Source ($r.env + '__' + ($r.rel -replace '\\','_'))
  $label = "$($r.env) $($r.rel)"

  # 目标文件必须存在（否则无从判断状态）
  if (-not (Test-Path -LiteralPath $live)) { $refused += "$label 目标文件不存在：$live"; continue }

  try { $cur = Get-Sha256 $live }
  catch { $refused += "$label 无法读取当前哈希（被独占/权限/磁盘异常）：$live -> $($_.Exception.Message)"; continue }
  if ($cur -eq $r.before_sha) { $skipped += "$label 已是改前状态，无需回滚"; continue }
  if ($cur -ne $r.after_sha) { $refused += "$label 第三种状态，拒绝覆盖：$live 当前 $cur（人工调查来源后再处置）"; continue }

  # 需要回滚：备份必须存在且完整性可证（哈希 = 登记改前哈希）
  if (-not (Test-Path -LiteralPath $src)) { $missing += "$label 来源缺备份：$src（该服本次可能未部署）"; continue }
  try { $sh = Get-Sha256 $src }
  catch { $refused += "$label 备份文件无法读取：$src -> $($_.Exception.Message)"; continue }
  if ($sh -ne $r.before_sha) { $refused += "$label 备份完整性不符（备份哈希≠改前哈希）：$src -> $sh"; continue }

  if ($DryRun) { $done += "$label [DryRun] 可回滚（当前=改后哈希，备份完整）"; continue }

  try {
    Copy-Item -LiteralPath $src -Destination $live -Force
  } catch {
    $refused += "$label 回滚写入失败：$($_.Exception.Message)"
    continue
  }
  try { $now = Get-Sha256 $live }
  catch { $refused += "$label 回滚后无法读取哈希：$live -> $($_.Exception.Message)"; continue }
  if ($now -eq $r.before_sha) { $done += "$label 已恢复改前哈希" }
  else { $refused += "$label 回滚后哈希不符：$live -> $now（现场保留，禁止再次覆盖）" }
}

Write-Host ''
$done    | ForEach-Object { "PASS     $_" }
$skipped | ForEach-Object { "SKIP     $_" }
$missing | ForEach-Object { "NOBACKUP $_" }
$refused | ForEach-Object { "REFUSED  $_" }

if ($refused.Count -gt 0) {
  Write-Host ''
  Write-Host 'rollback: FAIL（存在拒绝项，需人工调查；未覆盖任何第三种状态文件）'
  exit 1
}
if ($missing.Count -gt 0) {
  Write-Host ''
  Write-Host 'rollback: PARTIAL（上述文件有改后哈希但来源缺备份，未回滚；其余已处理）'
  exit 1
}
if ($DryRun) { Write-Host 'rollback: DryRun PASS（未改动任何文件）'; exit 0 }
Write-Host 'rollback: PASS（本次范围内全部回到改前状态）'
exit 0
