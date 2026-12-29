# G22-454 check.ps1  只读断言脚本（不写 Production、不启停服务、不执行任何 BAT）
param(
  [string]$Root = 'D:\G22_CENTER\07_Deploy\G22-454',
  [string]$Prod = 'D:\G22_CENTER\01_Server\Production'
)
$ErrorActionPreference = 'Stop'

function ReadUtf8([string]$Path) {
  if (-not (Test-Path -LiteralPath $Path)) { return '' }
  return [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8)
}
function ReadUtf8Lines([string]$Path) {
  $t = ReadUtf8 -Path $Path
  if ([string]::IsNullOrEmpty($t)) { return @() }
  return @($t -split "`r?`n" | Where-Object { $_ -match '\S' })
}

$fail = 0; $pass = 0; $i = 0
function Assert([string]$name, [bool]$ok, [string]$detail = '') {
  $script:i++
  if ($ok) { $script:pass++; "[{0:00}] PASS  {1}  {2}" -f $script:i, $name, $detail }
  else { $script:fail++; "[{0:00}] FAIL  {1}  {2}" -f $script:i, $name, $detail }
}

"=== G22-454 CHECK RUN ==="
"TIME   = " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz')
"USER   = $env:USERDOMAIN\$env:USERNAME"
"ADMIN  = " + ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
"ROOT   = $Root"
"PROD   = $Prod"
"PSVERSION = " + $PSVersionTable.PSVersion.ToString()
""

# --- 1. 交付文档 ---
$docs = @('REPORT.md','STARTUP_DEPENDENCY.md','RECOVERY_SOURCES.md','FIX_PLAN.md','ROLLBACK.md','BAT_INVENTORY.csv','SHA256SUMS.txt')
foreach ($d in $docs) { Assert "doc:$d" (Test-Path -LiteralPath (Join-Path $Root $d)) '' }

# --- 2. 证据 13 件 ---
$ev = @('E01_prod_root_71.txt','E02_prod_bat_inventory.tsv','E03_junctions.txt','E04_refs_bat_ps1.txt',
        'E05_root_script_contents.txt','E06_entry_exe_check.tsv','E07_prod_vs_repo_hash.tsv','E08_shortcuts.txt',
        'E09_services_raw.txt','E10_g22_tasks_actions.tsv','E11_recover_sources_20bat.tsv','E12_runtime_state.txt','E13_stop_refs.txt')
$evMissing = @($ev | Where-Object { -not (Test-Path -LiteralPath (Join-Path $Root "evidence\$_")) })
Assert 'evidence:13件齐全' ($evMissing.Count -eq 0) ("missing=" + ($evMissing -join ','))

# --- 3. BAT 清单 49 行 ---
$inv = Import-Csv -LiteralPath (Join-Path $Root 'BAT_INVENTORY.csv')
Assert 'BAT_INVENTORY 行数=49' ($inv.Count -eq 49) ("rows=" + $inv.Count)
Assert 'BAT_INVENTORY 列齐全' (($inv[0].PSObject.Properties.Name -join ',') -eq 'RelPath,Bytes,LastWrite,SHA256,Role,Priority') ($inv[0].PSObject.Properties.Name -join ',')

# --- 4. 生产根 71 项 / 根 BAT 20 ---
$prodRoot = @(Get-ChildItem -LiteralPath $Prod -Force)
Assert 'Production 顶层=71' ($prodRoot.Count -eq 71) ("count=" + $prodRoot.Count)
$rootBat = @(Get-ChildItem -LiteralPath $Prod -File -Filter *.bat -Force | Where-Object { $_.DirectoryName -eq $Prod })
Assert 'Production 根 BAT=20' ($rootBat.Count -eq 20) ("count=" + $rootBat.Count)

# --- 5. 生产 49 支 BAT 与清单逐支哈希一致（零写入证明）---
$recur = @(Get-ChildItem -LiteralPath $Prod -Recurse -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.bat','.cmd' })
Assert 'Production 递归 BAT/CMD=49' ($recur.Count -eq 49) ("count=" + $recur.Count)
$hashBad = @()
foreach ($f in $recur) {
  $rel = $f.FullName.Substring($Prod.Length + 1)
  $row = $inv | Where-Object { $_.RelPath -eq $rel }
  if (-not $row) { $hashBad += "$rel(不在清单)"; continue }
  $h = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
  if ($h -ne $row.SHA256 -or $f.Length -ne [int64]$row.Bytes) { $hashBad += $rel }
}
Assert '生产 BAT 逐支哈希/字节与清单一致' ($hashBad.Count -eq 0) ("diff=" + ($hashBad -join ','))

# --- 6. 仓库 20/20 MATCH ---
$e07 = ReadUtf8Lines -Path (Join-Path $Root 'evidence\E07_prod_vs_repo_hash.tsv')
$e07bad = @($e07 | Where-Object { $_ -notmatch 'True' })
Assert 'E07 仓库比对 20 行全 True' (($e07.Count -eq 20) -and ($e07bad.Count -eq 0)) ("rows=" + $e07.Count + " notTrue=" + $e07bad.Count)

# --- 7. Junction 8 处全部可达 ---
$junc = @(Get-ChildItem -LiteralPath $Prod -Recurse -Directory -Force -ErrorAction SilentlyContinue | Where-Object { $_.LinkType -eq 'Junction' })
$juncBad = @($junc | Where-Object { -not (Test-Path -LiteralPath $_.Target) })
Assert 'Junction=8 且目标全部可达' (($junc.Count -eq 8) -and ($juncBad.Count -eq 0)) ("count=" + $junc.Count + " bad=" + $juncBad.Count)

# --- 8. 退役缺失件不在位、无引用 ---
Assert '10_频道进度监视.bat 不在生产根' (-not (Test-Path -LiteralPath (Join-Path $Prod '10_频道进度监视.bat'))) ''
Assert '09_StopAll.bat 全库不存在(文案误指)' ((@(Get-ChildItem -LiteralPath $Prod -Recurse -File -Force -ErrorAction SilentlyContinue | Where-Object Name -eq '09_StopAll.bat')).Count -eq 0) ''

# --- 9. 同哈希副本合计 65 ---
$e11 = ReadUtf8Lines -Path (Join-Path $Root 'evidence\E11_recover_sources_20bat.tsv')
$sum = 0
foreach ($l in $e11) { $sum += [int](($l -split "`t")[1]) }
Assert 'E11 同哈希副本合计=65' (($e11.Count -eq 20) -and ($sum -eq 65)) ("rows=" + $e11.Count + " sum=" + $sum)

# --- 10. 运行态：0 进程 / 0 端口 ---
$psPat = 'GameServer|LoginServer2|Coordinator|Auction|XMLDB|MabiMessengerServer|Authenticator_Console|redis-server|MabinogiCashShop|ClientD'
$proc = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match $psPat })
Assert '服务进程数=0（未启停）' ($proc.Count -eq 0) ("count=" + $proc.Count)
$ports = @(13001,8002,15001,11110,11700,7189,21000,21020,11022,11031,11033)
$listen = @($ports | Where-Object { Get-NetTCPConnection -LocalPort $_ -State Listen -ErrorAction SilentlyContinue })
Assert '11 端口全 CLOSED' ($listen.Count -eq 0) ("listening=" + ($listen -join ','))

# --- 11. 云盘进程 0 ---
$cloud = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'ecloud|CloudSync|189cloud' })
Assert '天翼云盘进程=0' ($cloud.Count -eq 0) ("count=" + $cloud.Count)

# --- 12. 受保护文件 5 项哈希未变 ---
$prot = @{
  'D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md' = '8E1433EA23B65209'
  'D:\g20s2\docs\G20魔改知识档案.md'                    = '0017942113058555'
  'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1'    = '38AA6F43C65744B2'
  'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1' = '2C1990F8F3CE3753'
  'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1'    = 'F0683B94596997B2'
}
$protBad = @()
foreach ($k in $prot.Keys) {
  if (-not (Test-Path -LiteralPath $k)) { $protBad += "$k(MISSING)"; continue }
  $ph = (Get-FileHash -LiteralPath $k -Algorithm SHA256).Hash.Substring(0,16)
  if ($ph -ne $prot[$k]) { $protBad += "$k($ph)" }
}
Assert '保护文件 5 项哈希未变' ($protBad.Count -eq 0) ("diff=" + ($protBad -join ','))

# --- 13. 文档口径关键断言 ---
$rep = ReadUtf8 -Path (Join-Path $Root 'REPORT.md')
Assert 'REPORT 含 NOT TESTED' ($rep -match 'NOT TESTED') ''
Assert 'REPORT 含 BLOCKED' ($rep -match 'BLOCKED') ''
Assert 'REPORT 恢复需求=0' ($rep -match '恢复需求\s*=\s*0') ''
Assert 'REPORT 未把启动写成 PASS' (-not ($rep -match '(实际启动|能否登录)[^。\n]{0,20}PASS')) ''
Assert 'REPORT 声明生产零写入' ($rep -match '生产零写入') ''
$dep = ReadUtf8 -Path (Join-Path $Root 'STARTUP_DEPENDENCY.md')
Assert 'DEPENDENCY 含 P0/P1/P2' (($dep -match 'P0') -and ($dep -match 'P1') -and ($dep -match 'P2')) ''
$rec = ReadUtf8 -Path (Join-Path $Root 'RECOVERY_SOURCES.md')
Assert 'RECOVERY 含无法确认来源' ($rec -match '无法确认来源') ''
Assert 'RECOVERY 含 BLOCKED' ($rec -match 'BLOCKED') ''
$fix = ReadUtf8 -Path (Join-Path $Root 'FIX_PLAN.md')
Assert 'FIX_PLAN 全部待授权' (($fix -match '待授权') -and ($fix -match 'NOT IMPLEMENTED')) ''
$rb = ReadUtf8 -Path (Join-Path $Root 'ROLLBACK.md')
Assert 'ROLLBACK 禁用 force/reset --hard' (($rb -match 'push --force') -and ($rb -match 'reset --hard')) ''

# --- 14. 仓库工作区状态 ---
$git = 'C:\Program Files\Git\cmd\git.exe'
$repo = 'D:\G22_CENTER\04_Repository\g22-ops'
$status = @(& $git -C $repo status --porcelain 2>$null)
$prodStaged = @($status | Where-Object { $_ -match '01_Server|Production' })
Assert '仓库无 Production 相关改动' ($prodStaged.Count -eq 0) ("hits=" + ($prodStaged -join ' | '))
$wtLine = @($status | Where-Object { $_ -match '^\?\?' -and $_ -match 'watch_ch01' })
Assert '历史未跟踪件保持未跟踪未提交' ($wtLine.Count -eq 1) ("hits=" + $wtLine.Count)

# --- 15. SHA256SUMS 全 MATCH ---
$sumFile = Join-Path $Root 'SHA256SUMS.txt'
$bad = @()
if (Test-Path -LiteralPath $sumFile) {
  foreach ($line in (ReadUtf8Lines -Path $sumFile)) {
    $sp = $line.IndexOf('  ')
    if ($sp -lt 0) { $bad += "BADLINE:$line"; continue }
    $hash = $line.Substring(0, $sp).Trim()
    $rel = $line.Substring($sp + 2).Trim()
    $fp = Join-Path $Root $rel
    if (-not (Test-Path -LiteralPath $fp)) { $bad += "$rel(MISSING)"; continue }
    if ((Get-FileHash -LiteralPath $fp -Algorithm SHA256).Hash -ne $hash) { $bad += $rel }
  }
  Assert 'SHA256SUMS 全部 MATCH' ($bad.Count -eq 0) ("bad=" + ($bad -join ','))
} else {
  Assert 'SHA256SUMS 全部 MATCH' $false 'file missing'
}

""
"SUMMARY: PASS=$pass FAIL=$fail TOTAL=$i"
if ($fail -eq 0) { "CHECK RESULT = PASS" } else { "CHECK RESULT = FAIL" }
exit $(if ($fail -eq 0) { 0 } else { 1 })
