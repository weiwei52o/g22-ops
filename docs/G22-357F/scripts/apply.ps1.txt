# G22-357 apply.ps1 —— 落生产（仅在复核批准后执行）
# 用法：pwsh -NoProfile -File apply.ps1                 （ch1 + house 两侧）
#       pwsh -NoProfile -File apply.ps1 -Env ch1        （仅一侧）
#       pwsh -NoProfile -File apply.ps1 -DryRun         （只校验出计划，零写入）
# G22-357D 补强：
#   · 写前对「本次全部目标」做前置校验（现役存在/改前哈希/字节、staged 存在/staged 哈希/字节），
#     任一不符整体中止，生产零写入；
#   · 登记表范围校验：环境∈{ch1,house}、相对路径∈本次六文件范围、tag 匹配、行数=侧数×3、无重复无多余；
#   · 写入后逐文件核验改后哈希；任一不符立即停止后续写入，明确列出「已写入 / 校验失败 / 未写入」。
# G22-357F 补强（写入失败保护）：
#   · 写入改三段式：同目录临时文件 → 校验临时文件哈希 → 原子替换（Move-Item 同卷 rename），
#     写窗口只剩一次 rename，避免「复制一半」把生产写成半截文件；
#   · 每个目标在真正动手前重读现役哈希、重读 staged 哈希，捕捉「预校验与复制之间被改动」；
#   · 复制/替换异常后立即重读目标文件哈希，按 before / after / 其它 三分类，
#     不得未经核验就把目标算作「未写入」；
#   · 目标一旦是第三种哈希，一律列「状态不明（必须人工调查）」，脚本不重试、不覆盖、不删现场；
#   · 生产路径保护：-BaseDir / -Root 不是默认值时，必须显式带 -AllowCustomPath（沙箱测试用）。
# 约束：不启停服务；落盘前二次备份并校验备份哈希；不删除目录、不清理、不改库。
# 退出码：0=PASS；1=前置校验失败（零写入）；2=写入阶段安全中止（目标已确认未写入）；
#         3=状态不明·可读的第三种哈希（须回滚+人工调查）；4=参数/登记表范围不合法（零写入）；
#         5=状态不明·本次无法确认目标内容（读不到/竞态/临时文件异常），禁止自动重试。
param(
  [ValidateSet('ch1','house','both')][string]$Env = 'both',
  [string]$BaseDir = 'D:\G22_CENTER\01_Server\Production',
  [string]$Root    = $PSScriptRoot,
  [switch]$DryRun,
  [switch]$AllowCustomPath
)
$ErrorActionPreference = 'Stop'

function Get-Sha256([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }
function Try-Sha256([string]$p) { try { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash } catch { $null } }
function Test-IsSha256([string]$h) { [bool]($h -match '^[0-9A-Fa-f]{64}$') }
function Normalize-Dir([string]$p) {
  try { [IO.Path]::GetFullPath($p).TrimEnd('\').ToLowerInvariant() } catch { $p.TrimEnd('\').ToLowerInvariant() }
}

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

# ---------- 0. 生产路径保护（357F） ----------
$DefaultBase = 'D:\G22_CENTER\01_Server\Production'
$baseIsDefault = (Normalize-Dir $BaseDir) -eq (Normalize-Dir $DefaultBase)
$rootIsDefault = (Normalize-Dir $Root) -eq (Normalize-Dir $PSScriptRoot)
if ((-not $baseIsDefault -or -not $rootIsDefault) -and -not $AllowCustomPath) {
  Write-Host 'apply: FAIL 目标路径不是默认生产路径，已拒绝执行（零写入）'
  Write-Host "  - BaseDir = $BaseDir"
  Write-Host "  - 默认值   = $DefaultBase"
  Write-Host "  - Root     = $Root"
  Write-Host "  - 默认值   = $PSScriptRoot"
  Write-Host '  说明：改路径只用于沙箱测试，必须显式带 -AllowCustomPath 才允许；生产部署请用默认值、不要带该开关。'
  exit 4
}
$pathNote = if ($baseIsDefault -and $rootIsDefault) { '默认生产路径' } else { '自定义路径（-AllowCustomPath 已确认，沙箱/测试）' }
Write-Host "生效路径：BaseDir=$BaseDir；Root=$Root；Env=$Env；$pathNote"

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

# ---------- 3. 备份 + 三段式写入 + 改后逐文件校验 ----------
$ts = Get-Date -Format 'yyyyMMdd_HHmmss'
$bakDir = Join-Path $Root "apply_backup_$ts"
New-Item -ItemType Directory -Path $bakDir -Force | Out-Null

$log = @()
$written = @()
$unknown = @()
$notWritten = @()
$exitCode = 0
$abortMsg = ''
$restList = { param($from) if ($from -lt $plan.Count) { @($plan[$from..($plan.Count-1)] | ForEach-Object { "$($_.env) $($_.rel)" }) } else { @() } }

# @HOOK-A
for ($i = 0; $i -lt $plan.Count; $i++) {
  $p = $plan[$i]
  $bak = Join-Path $bakDir $p.bakName
  $label = "$($p.env) $($p.rel)"

  # 3a 动手前重读现役（捕捉「预校验 → 备份」之间被改动）
  $cur = Try-Sha256 $p.live
  if ($null -eq $cur) {
    $unknown += "$label 现役文件无法读取：$($p.live)（本次未写入，须人工确认）"
    $abortMsg = "现役文件不可读，停止后续写入：$($p.rel) [$($p.env)]"
    $exitCode = 5
    $notWritten += (& $restList ($i + 1))
    break
  }
  if ($cur -ne $p.before) {
    $unknown += "$label 现役在预校验后被改动：现 $cur（期望 $($p.before)）——未覆盖，人工调查来源"
    $abortMsg = "现役在预校验后变成第三种状态，拒绝覆盖：$($p.rel) [$($p.env)]"
    $exitCode = 3
    $notWritten += (& $restList ($i + 1))
    break
  }

  # 3b 备份 + 备份完整性校验 + 备份期间现役是否被改动
  try {
    Copy-Item -LiteralPath $p.live -Destination $bak -Force
  } catch {
    $unknown += "$label 备份失败：$($p.live) -> $bak；$($_.Exception.Message)"
    $abortMsg = "备份失败，停止后续写入：$($p.rel) [$($p.env)]"
    $exitCode = 5
    $notWritten += (& $restList ($i + 1))
    break
  }
  $bh = Try-Sha256 $bak
  if ($null -eq $bh -or $bh -ne $p.before) {
    $unknown += "$label 备份完整性不符：$bak -> $(if($null -eq $bh){'(读取失败)'}else{$bh})（期望 $($p.before)）"
    $abortMsg = "备份校验失败（备份哈希≠改前哈希），停止后续写入：$($p.rel) [$($p.env)]"
    $exitCode = 3
    $notWritten += (& $restList ($i + 1))
    break
  }
  $lb2 = Try-Sha256 $p.live
  if ($null -eq $lb2 -or $lb2 -ne $bh) {
    $unknown += "$label 备份期间现役被改动：现 $(if($null -eq $lb2){'(读取失败)'}else{$lb2}) ≠ 备份 $bh——未覆盖，人工调查"
    $abortMsg = "备份期间现役发生变化，拒绝写入：$($p.rel) [$($p.env)]"
    $exitCode = 3
    $notWritten += (& $restList ($i + 1))
    break
  }

  # 3c 复制前重读 staged（捕捉「预校验 → 复制」之间被改动）
  $sh = Try-Sha256 $p.staged
  if ($null -eq $sh) {
    $abortMsg = "staged 文件不可读，停止后续写入：$($p.rel) [$($p.env)]"
    $exitCode = 2
    $notWritten += $label
    $notWritten += (& $restList ($i + 1))
    break
  }
  if ($sh -ne $p.after) {
    $abortMsg = "staged 在预校验后被改动（现 $sh ≠ 期望 $($p.after)），已中止、未复制：$($p.rel) [$($p.env)]"
    $exitCode = 2
    $notWritten += $label
    $notWritten += (& $restList ($i + 1))
    break
  }

  # 3d 复制到同目录临时文件并校验（此时生产目标一个字节都还没动）
  $tmp = "$($p.live).g22tmp-$ts-$i"
  try {
    Copy-Item -LiteralPath $p.staged -Destination $tmp -Force
  } catch {
    Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    $h = Try-Sha256 $p.live
    if ($null -eq $h) {
      $unknown += "$label 临时文件复制失败且现役不可读：$($p.live)（$($_.Exception.Message)）"
      $exitCode = 5
    } elseif ($h -eq $p.before) {
      $notWritten += $label
      $exitCode = 2
    } elseif ($h -eq $p.after) {
      $written += $label
      $exitCode = 3
    } else {
      $unknown += "$label 临时文件复制失败且现役为第三种状态：现 $h"
      $exitCode = 5
    }
    $abortMsg = "临时文件复制失败：$($p.rel) [$($p.env)]；$($_.Exception.Message)"
    $notWritten += (& $restList ($i + 1))
    break
  }
  $th = Try-Sha256 $tmp
  # @HOOK-B0
  if ($null -eq $th -or $th -ne $p.after) {
    $leftTmp = $tmp
    $unknown += "$label 临时文件校验失败：$tmp -> $(if($null -eq $th){'(读取失败)'}else{$th})；现役未被替换（临时件已删）"
    Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    $abortMsg = "临时文件哈希不符，已中止、生产未替换：$($p.rel) [$($p.env)]"
    $exitCode = 5
    $notWritten += $label
    $notWritten += (& $restList ($i + 1))
    break
  }

  # @HOOK-B
  # 3e 替换前最后一次确认现役仍是改前哈希（把「检查 → rename」窗口压到一条语句）
  $lb3 = Try-Sha256 $p.live
  if ($null -eq $lb3 -or $lb3 -ne $p.before) {
    $unknown += "$label 替换前一刻现役已不是改前哈希：现 $(if($null -eq $lb3){'(读取失败)'}else{$lb3})（期望 $($p.before)）——未覆盖，人工调查；临时件保留在 $tmp"
    $abortMsg = "替换前现役发生变化，拒绝覆盖：$($p.rel) [$($p.env)]"
    $exitCode = 3
    $notWritten += $label
    $notWritten += (& $restList ($i + 1))
    break
  }
  # 3e-2 替换前最后一次校验临时件（压缩「临时件校验 → rename」之间被改动的窗口）
  $th2 = Try-Sha256 $tmp
  if ($null -eq $th2 -or $th2 -ne $p.after) {
    $lv = Try-Sha256 $p.live
    Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    if ($null -ne $lv -and $lv -eq $p.before) {
      $unknown += "$label 临时件在替换前被改动：$tmp -> $(if($null -eq $th2){'(读取失败)'}else{$th2})（期望 $($p.after)）；现役经复核仍为改前哈希 $lv，未被替换，临时件已删"
      $notWritten += $label
    } else {
      $unknown += "$label 临时件在替换前被改动，且现役复核为第三种状态：现 $(if($null -eq $lv){'(读取失败)'}else{$lv})（期望改前 $($p.before)）；临时件已删，人工调查"
    }
    $abortMsg = "临时件在替换前被改动，已中止、生产未替换：$($p.rel) [$($p.env)]"
    $exitCode = 5
    $notWritten += (& $restList ($i + 1))
    break
  }

  # @HOOK-B1
  # 3f 原子替换（同卷 rename，写窗口只剩这一步）
  $moved = $true
  try {
    Move-Item -LiteralPath $tmp -Destination $p.live -Force
  } catch {
    $moved = $false
    $moveErr = $_.Exception.Message
    $abortMsg = "替换（rename）失败，已停止后续写入：$($p.rel) [$($p.env)]；$moveErr"
    $h = Try-Sha256 $p.live
    if ($null -eq $h) {
      $unknown += "$label 替换失败且现役不可读：$($p.live)（$moveErr）；临时件保留在 $tmp"
      $exitCode = 5
      $notWritten += (& $restList ($i + 1))
    } elseif ($h -eq $p.after) {
      $written += $label
      $abortMsg = "替换报错但现役已是改后哈希（视为已写入，需人工确认）：$($p.rel) [$($p.env)]"
      $exitCode = 3
      $notWritten += (& $restList ($i + 1))
    } elseif ($h -eq $p.before) {
      $notWritten += $label
      $abortMsg = "替换失败，现役仍为改前哈希（复核确认未替换）：$($p.rel) [$($p.env)]；$moveErr；临时件保留在 $tmp"
      $exitCode = 2
      $notWritten += (& $restList ($i + 1))
    } else {
      $unknown += "$label 替换失败且现役为第三种状态：现 $h（$moveErr）；临时件保留在 $tmp"
      $exitCode = 5
      $notWritten += (& $restList ($i + 1))
    }
    break
  }

  # @HOOK-C
  # 3f 替换后逐文件核验（失败不是 WARNING）
  $ah = Try-Sha256 $p.live
  $al = try { (Get-Item -LiteralPath $p.live).Length } catch { -1 }
  $ok = ($null -ne $ah -and $ah -eq $p.after)
  $log += [pscustomobject]@{ env=$p.env; rel=$p.rel; before=$p.before; after=$(if($null -eq $ah){'(读取失败)'}else{$ah}); bytes=$al; ok=$ok; backup=$bak }
  "{0,-6} {1,-46} {2} {3}B" -f $p.env, $p.rel, $(if($ok){'OK'}else{'UNKNOWN'}), $al

  if ($ok) {
    $written += $label
  } else {
    $unknown += "$label 替换后哈希不符：现 $(if($null -eq $ah){'(读取失败)'}else{$ah}) ≠ 期望 $($p.after)"
    $abortMsg = "换入后哈希不符，立即停止后续写入：$($p.rel) [$($p.env)]"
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
  Write-Host '  状态不明（必须人工调查，禁止自动重试、禁止直接覆盖）：'
  if ($unknown.Count -eq 0) { Write-Host '    （无）' } else { $unknown | ForEach-Object { Write-Host "    - $_" } }
  Write-Host '  未写入：'
  # 已进「状态不明」的目标不得再出现在「未写入」里（状态未核实的不能声称未写入）
  $unkLabels = @($unknown | ForEach-Object { ((($_ -split '\s+')[0..1]) -join ' ') })
  $notWrittenShown = @($notWritten | Where-Object { $unkLabels -notcontains $_ })
  if ($notWrittenShown.Count -eq 0) { Write-Host '    （无）' } else { $notWrittenShown | ForEach-Object { Write-Host "    - $_" } }
  Write-Host ''
  if ($exitCode -eq 5) {
    Write-Host '  处理：先确认「状态不明」文件的真实内容（重算哈希、与 staged/备份对照），再决定用 rollback.ps1 还是人工恢复；不要直接重跑 apply.ps1。'
  } elseif ($exitCode -eq 3) {
    Write-Host '  处理：文件已是第三种状态，须人工核对来源；「已写入」的文件如不需要可用 rollback.ps1 回滚（只接受「当前哈希=改后哈希」）。'
  } else {
    Write-Host '  处理：目标已确认未写入，核对上面原因后可重跑；备份目录与本脚本日志可用于复核。'
  }
  exit $exitCode
}

Write-Host 'apply: PASS（文件已落盘；功能验收需游戏内实测，不等于功能验收成功）'
Write-Host '提示：按运维规范重启对应服务进程后生效；本脚本不启停服务。'
exit 0
