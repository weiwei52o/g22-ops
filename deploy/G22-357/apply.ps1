# G22-357 apply.ps1 —— 落生产（仅在复核批准后执行）
# 用法：pwsh -NoProfile -File apply.ps1                 （ch1 + house 两侧）
#       pwsh -NoProfile -File apply.ps1 -Env ch1        （仅一侧）
#       pwsh -NoProfile -File apply.ps1 -DryRun         （只校验出计划，零写入）
# G22-357D 补强：
#   · 写前对「本次全部目标」做前置校验（现役存在/改前哈希/字节、staged 存在/staged 哈希/字节），
#     任一不符整体中止，生产零写入；
#   · 登记表范围校验：环境∈{ch1,house}、相对路径∈本次六文件范围、tag 匹配、行数=侧数×3、无重复无多余；
#   · 写入后逐文件核验改后哈希；任一不符立即停止后续写入，明确列出「已写入 / 校验失败 / 未写入」；
#   · 写入后哈希失败不是 WARNING，而是失败并给退出码，必须用 rollback.ps1 处置。
# 约束：不启停服务；落盘前二次备份并校验备份哈希；不删除目录、不清理、不改库。
# 退出码：0=PASS；1=前置校验失败（零写入）；2=写入阶段异常（备份/复制失败）；
#         3=写入后哈希不符（立即停止，需回滚）；4=参数/登记表范围不合法（零写入）
param(
  [ValidateSet('ch1','house','both')][string]$Env = 'both',
  [string]$BaseDir = 'D:\G22_CENTER\01_Server\Production',
  [string]$Root    = $PSScriptRoot,
  [switch]$DryRun
)
$ErrorActionPreference = 'Stop'

function Get-Sha256([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }
function Test-IsSha256([string]$h) { [bool]($h -match '^[0-9A-Fa-f]{64}$') }

# 本次允许的六文件范围（3 脚本 × 2 服）；改范围必须同时改这里与 staged_sha256.csv
$allowRel = @(
  'Zhengzong\castlenpc\tailormgr.mint',
  'Zhengzong\itemnpc\effecttool.mint',
  'Zhengzong\xinshou.mint'
)
$allowTagByRel = @{
  'Zhengzong\castlenpc\tailormgr.mint' = 'A_tailormgr'
  'Zhengzong\itemnpc\effecttool.mint'  = 'B_effecttool'
  'Zhengzong\xinshou.mint'             = 'C_xinshou'
}
$envDirMap = @{ 'ch1' = 'GameServer64_ch1'; 'house' = 'GameServer64_house' }

if (-not (Test-Path -LiteralPath $Root)) { Write-Host "apply: FAIL 部署根不存在 $Root"; exit 4 }
$csvPath = Join-Path $Root 'staged_sha256.csv'
if (-not (Test-Path -LiteralPath $csvPath)) { Write-Host "apply: FAIL 缺登记表 $csvPath"; exit 4 }

# ---------- 1. 登记表加载与范围校验（零写入） ----------
$rows = @(Import-Csv -LiteralPath $csvPath)
if ($rows.Count -eq 0) { Write-Host 'apply: FAIL 登记表为空（零写入）'; exit 4 }
$needCols = @('tag','env','rel','before_sha','after_sha','before_bytes','after_bytes')
$csvCols = @($rows[0].PSObject.Properties.Name)
$missCol = @($needCols | Where-Object { $csvCols -notcontains $_ })
if ($missCol.Count -gt 0) { Write-Host ("apply: FAIL 登记表缺列 " + ($missCol -join ', ')); exit 4 }

$scope = @()
foreach ($r in $rows) {
  $err = @()
  if ($envDirMap.Keys -notcontains $r.env) { $err += "env 非法「$($r.env)」" }
  if ($allowRel -notcontains $r.rel) { $err += "rel 超出本次范围「$($r.rel)」" }
  if ($allowTagByRel.ContainsKey($r.rel) -and $allowTagByRel[$r.rel] -ne $r.tag) { $err += "tag 与 rel 不匹配「$($r.tag) / $($r.rel)」" }
  if (-not (Test-IsSha256 $r.before_sha)) { $err += 'before_sha 非 64 位十六进制' }
  if (-not (Test-IsSha256 $r.after_sha)) { $err += 'after_sha 非 64 位十六进制' }
  foreach ($k in 'before_bytes','after_bytes') { if ($r.$k -notmatch '^\d+$') { $err += "$k 非整数" } }
  if ($r.rel -match '\.\.' -or $r.rel -match '^[A-Za-z]:') { $err += 'rel 含路径穿越' }
  if ($err.Count -gt 0) { $scope += "登记表非法行 [$($r.env)] [$($r.rel)]：" + ($err -join '；') }
}
if ($scope.Count -gt 0) { Write-Host 'apply: FAIL 登记表范围校验不通过（零写入）'; $scope | ForEach-Object { Write-Host "  - $_" }; exit 4 }

$sideCount = if ($Env -eq 'both') { 2 } else { 1 }
$expectTotal = 6
if ($rows.Count -gt $expectTotal) {
  Write-Host "apply: FAIL 登记表行数 $($rows.Count) 超过六文件范围上限 $expectTotal，零写入"
  exit 4
}
$dup = $rows | Group-Object { "$($_.env)|$($_.rel)" } | Where-Object { $_.Count -gt 1 }
if ($dup) { Write-Host 'apply: FAIL 登记表存在重复目标（零写入）'; $dup | ForEach-Object { Write-Host "  - $($_.Name)" }; exit 4 }

# -Env 过滤：单服时只处理该服 3 个目标；另一服的登记行不参与、也不因它缺失而失败
if ($Env -ne 'both') {
  $rows = @($rows | Where-Object { $_.env -eq $Env })
  if ($rows.Count -ne $allowRel.Count) {
    Write-Host "apply: FAIL 登记表中 env=$Env 的目标数 $($rows.Count) ≠ 期望 $($allowRel.Count)，零写入"
    exit 4
  }
  $missRel = @($allowRel | Where-Object { $rows.rel -notcontains $_ })
  if ($missRel.Count -gt 0) { Write-Host "apply: FAIL 登记表缺 env=$Env 的目标：" + ($missRel -join '、') + '，零写入'; exit 4 }
} else {
  if ($rows.Count -ne $expectTotal) {
    Write-Host "apply: FAIL 登记表行数 $($rows.Count) ≠ 期望 $expectTotal（both：2 侧 × 3 文件），零写入"
    exit 4
  }
  foreach ($e in $envDirMap.Keys) {
    $n = @($rows | Where-Object { $_.env -eq $e }).Count
    if ($n -ne $allowRel.Count) { Write-Host "apply: FAIL env=$e 的目标数 $n ≠ $($allowRel.Count)，零写入"; exit 4 }
  }
}

# ---------- 2. 前置校验：现役 + staged 全部逐项（零写入） ----------
$plan = @()
$stop = @()
foreach ($r in $rows) {
  $live = Join-Path $BaseDir ($envDirMap[$r.env] + '\data\script\' + $r.rel)
  $stg  = Join-Path $Root ('staged\' + $r.env + '\' + $r.rel)
  $bakName = $r.env + '__' + ($r.rel -replace '\\','_')

  if (-not (Test-Path -LiteralPath $live)) { $stop += "缺现役文件：$live" }
  else {
    try {
      $h = Get-Sha256 $live
      $b = (Get-Item -LiteralPath $live).Length
      if ($h -ne $r.before_sha) { $stop += "现役改前哈希不符（已被改动或已打过补丁）：$live -> $h" }
      elseif ($b -ne [int64]$r.before_bytes) { $stop += "现役字节数不符：$live -> $b（登记 $($r.before_bytes)）" }
    } catch {
      $stop += "现役文件无法读取（被独占/权限/磁盘异常）：$live -> $($_.Exception.Message)"
    }
  }

  if (-not (Test-Path -LiteralPath $stg)) { $stop += "缺 staged 文件：$stg" }
  else {
    try {
      $sh = Get-Sha256 $stg
      $sb = (Get-Item -LiteralPath $stg).Length
      if ($sh -ne $r.after_sha) { $stop += "staged 哈希不符（staged 包被改动或登记表过期）：$stg -> $sh" }
      elseif ($sb -ne [int64]$r.after_bytes) { $stop += "staged 字节数不符：$stg -> $sb（登记 $($r.after_bytes)）" }
    } catch {
      $stop += "staged 文件无法读取：$stg -> $($_.Exception.Message)"
    }
  }

  $plan += [pscustomobject]@{
    env = $r.env; rel = $r.rel; live = $live; staged = $stg; bakName = $bakName
    before = $r.before_sha; after = $r.after_sha
  }
}

if ($stop.Count -gt 0) {
  Write-Host "apply: FAIL 前置校验不通过，生产零写入（共 $($stop.Count) 项）"
  $stop | ForEach-Object { Write-Host "  - $_" }
  exit 1
}

Write-Host "apply 前置校验 PASS：$($plan.Count) 个目标（-Env $Env）"
$plan | ForEach-Object { Write-Host ("  计划 {0,-6} {1}" -f $_.env, $_.rel) }

if ($DryRun) {
  Write-Host ''
  Write-Host 'DryRun：仅校验与列计划，未写入任何文件、未创建备份目录。'
  exit 0
}

# ---------- 3. 备份 + 写入 + 改后逐文件校验 ----------
$ts = Get-Date -Format 'yyyyMMdd_HHmmss'
$bakDir = Join-Path $Root "apply_backup_$ts"
New-Item -ItemType Directory -Path $bakDir -Force | Out-Null

$log = @()
$written = @()
$failed  = @()
$notWritten = @()
$exitCode = 0
$abortMsg = ''
$restList = { param($from) if ($from -lt $plan.Count) { @($plan[$from..($plan.Count-1)] | ForEach-Object { "$($_.env) $($_.rel)" }) } else { @() } }

for ($i = 0; $i -lt $plan.Count; $i++) {
  $p = $plan[$i]
  $bak = Join-Path $bakDir $p.bakName

  # 3a 备份 + 备份完整性校验
  try {
    Copy-Item -LiteralPath $p.live -Destination $bak -Force
    $bh = Get-Sha256 $bak
  } catch {
    $abortMsg = "备份失败：$($p.live) -> $bak；$($_.Exception.Message)"
    $exitCode = 2
    $notWritten += "$($p.env) $($p.rel)"
    $notWritten += (& $restList ($i + 1))
    break
  }
  if ($bh -ne $p.before) {
    $abortMsg = "备份校验失败（备份哈希≠改前哈希）：$bak -> $bh"
    $exitCode = 2
    $notWritten += "$($p.env) $($p.rel)"
    $notWritten += (& $restList ($i + 1))
    break
  }

  # 3b 写入
  try {
    Copy-Item -LiteralPath $p.staged -Destination $p.live -Force
  } catch {
    $abortMsg = "写入失败：$($p.staged) -> $($p.live)；$($_.Exception.Message)"
    $exitCode = 2
    $notWritten += "$($p.env) $($p.rel)"
    $notWritten += (& $restList ($i + 1))
    break
  }

  # 3c 改后校验（失败不是 WARNING）
  try {
    $ah = Get-Sha256 $p.live
    $al = (Get-Item -LiteralPath $p.live).Length
    $ok = ($ah -eq $p.after)
  } catch {
    $ah = "(读取失败)"; $al = -1; $ok = $false
  }
  $log += [pscustomobject]@{ env=$p.env; rel=$p.rel; before=$p.before; after=$ah; bytes=$al; ok=$ok; backup=$bak }
  "{0,-6} {1,-46} {2} {3}B" -f $p.env, $p.rel, $(if($ok){'OK'}else{'FAIL'}), $al

  if ($ok) {
    $written += "$($p.env) $($p.rel)"
  } else {
    $failed += "$($p.env) $($p.rel)（现 $ah ≠ 期望 $($p.after)）"
    $abortMsg = "写入后哈希不符，立即停止后续写入：$($p.rel) [$($p.env)]"
    $exitCode = 3
    $notWritten += (& $restList ($i + 1))
    break
  }
}

$logPath = Join-Path $Root "apply_log_$ts.csv"
if ($log.Count -gt 0) { $log | Export-Csv -LiteralPath $logPath -NoTypeInformation -Encoding UTF8 }

Write-Host ''
Write-Host "备份目录：$bakDir"
if ($log.Count -gt 0) { Write-Host "apply 日志：$logPath" }

if ($exitCode -ne 0) {
  Write-Host ''
  Write-Host "apply: FAIL —— $abortMsg"
  Write-Host '  已写入并校验通过：'
  if ($written.Count -eq 0) { Write-Host '    （无）' } else { $written | ForEach-Object { Write-Host "    - $_" } }
  Write-Host '  已写入但校验失败（必须回滚）：'
  if ($failed.Count -eq 0) { Write-Host '    （无）' } else { $failed | ForEach-Object { Write-Host "    - $_" } }
  Write-Host '  未写入：'
  if ($notWritten.Count -eq 0) { Write-Host '    （无）' } else { $notWritten | ForEach-Object { Write-Host "    - $_" } }
  Write-Host ''
  if ($exitCode -eq 3) {
    Write-Host '  处理：用 rollback.ps1 回滚已写入文件（只接受「当前哈希=改后哈希」），再人工调查磁盘/杀软/写盘异常。'
  } else {
    Write-Host '  处理：核对上面失败原因后重跑；已写入部分如不需要可用 rollback.ps1 回滚。'
  }
  exit $exitCode
}

Write-Host 'apply: PASS（文件已落盘；功能验收需游戏内实测，不等于功能验收成功）'
Write-Host '提示：按运维规范重启对应服务进程后生效；本脚本不启停服务。'
exit 0
