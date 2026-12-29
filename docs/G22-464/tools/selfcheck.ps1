# G22-464 selfcheck.ps1 : Git 侧门禁（普通新增提交，不使用 force/reset/rebase/amend）
# 用法:
#   & selfcheck.ps1 -SkipGit          # 提交前：只跑文档/哈希门禁
#   & selfcheck.ps1                   # 推送后：文档 + 三端一致性
param(
  [switch]$SkipGit,
  [string]$Repo = 'D:\G22_CENTER\04_Repository\g22-ops',
  [string]$ExpectParent = '6ea7ae5ed1b4723a4b83df061543b3f68c2dfded',
  [int]$ExpectTags = 30
)
$ErrorActionPreference = 'Stop'
$git = 'C:\Program Files\Git\cmd\git.exe'
$logDir = 'D:\G22_CENTER\07_Deploy\G22-464\logs'
if (-not (Test-Path -LiteralPath $logDir)) { New-Item -ItemType Directory -Path $logDir | Out-Null }

$script:pass = 0
$script:fail = 0
$lines = New-Object System.Collections.Generic.List[string]
function Say([string]$s) { $lines.Add($s); Write-Host $s }
function Gate([string]$id, [string]$name, [bool]$ok, [string]$detail) {
  if ($ok) { $script:pass++; Say ("[PASS] {0} {1} :: {2}" -f $id, $name, $detail) }
  else     { $script:fail++; Say ("[FAIL] {0} {1} :: {2}" -f $id, $name, $detail) }
}
function Git([string[]]$args) { & $git -C $Repo @args 2>$null }

Say "# G22-464 SELFCHECK  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  SkipGit=$SkipGit"

# ---------- 静态：交付目录哈希自洽 ----------
$root = 'D:\G22_CENTER\07_Deploy\G22-464'
$sumFail = @()
foreach ($line in (Get-Content -LiteralPath "$root\SHA256SUMS.txt" -Encoding UTF8)) {
  if ([string]::IsNullOrWhiteSpace($line)) { continue }
  $parts = $line -split '  '
  if ($parts.Count -lt 3) { $sumFail += ('格式异常: ' + $line); continue }
  $p = Join-Path $root ($parts[2..($parts.Count-1)] -join '  ')
  if (-not (Test-Path -LiteralPath $p)) { $sumFail += ('缺失: ' + $parts[2]); continue }
  if ((Get-FileHash -Algorithm SHA256 -LiteralPath $p).Hash -ne $parts[0]) { $sumFail += ('哈希不符: ' + $parts[2]) }
}
Gate 'G0' '交付目录 SHA256SUMS 自洽' ($sumFail.Count -eq 0) ("异常=" + ($(if ($sumFail.Count) { $sumFail -join ';' } else { '无' })))

# ---------- 仓库副本齐备 ----------
$repoDocs = Join-Path $Repo 'docs\G22-464'
if (-not (Test-Path -LiteralPath $repoDocs)) { New-Item -ItemType Directory -Path $repoDocs | Out-Null }
$need = @('REPORT.md','P1_TRANSACTION_ATOMICITY.md','P1_CANDIDATE_REVISION_MANIFEST.csv','P1_CANDIDATE_DIFFS.md','EFFECTTOOL_FINAL_REVIEW.md','ITEMDROPTYPE_REVIEW.md','BLOCKED_ITEMS.md','EVIDENCE_MANIFEST.csv','SHA256SUMS.txt')
$miss = @()
foreach ($n in $need) { if (-not (Test-Path -LiteralPath (Join-Path $repoDocs $n))) { $miss += $n } }
Gate 'G0b' '仓库副本 9 件齐备' ($miss.Count -eq 0) ("缺失=" + ($(if ($miss.Count) { $miss -join ',' } else { '无' })))

if ($SkipGit) {
  Say ''
  Say ("RESULT(SkipGit): PASS=$script:pass FAIL=$script:fail")
  $lines | Set-Content -LiteralPath (Join-Path $logDir 'SELFCHECK.log') -Encoding UTF8
  if ($script:fail -gt 0) { exit 1 }
  exit 0
}

# ---------- Git 门禁 ----------
$head = (& $git -C $Repo rev-parse HEAD).Trim()
$parent = ((& $git -C $Repo rev-parse "$head^") 2>$null)
$parent = ($parent | Select-Object -First 1)
if ($parent) { $parent = $parent.Trim() }
Gate 'G1' 'HEAD parent 链（= 463 收尾提交）' ($parent -eq $ExpectParent) ("parent=" + $parent)

$tags = @(& $git -C $Repo tag)
Gate 'G2' 'tag 数不变' ($tags.Count -eq $ExpectTags) ("tags=" + $tags.Count + " 期望=" + $ExpectTags)

$status = @(& $git -C $Repo status --porcelain)
$unexpected = @()
foreach ($s in $status) {
  if ($s -match 'watch_ch01') { continue }
  if ($s -match '^\?\? docs/G22-464/' -or $s -match '^\?\? docs\\G22-464') { continue }
  if ($s -match 'docs/G22-464') { continue }
  $unexpected += $s
}
Gate 'G3' '工作区无意外脏文件' ($unexpected.Count -eq 0) ("异常=" + ($(if ($unexpected.Count) { $unexpected -join ' | ' } else { '无（watch_ch01 已知脏文件已豁免）' })))

$msg = (& $git -C $Repo log -1 --pretty=%B)
$bad = @()
foreach ($w in @('force','amend','rebase','reset','--hard')) { if ($msg -match $w) { $bad += $w } }
Gate 'G4' 'commit message 无危险动词' ($bad.Count -eq 0) ("命中=" + ($(if ($bad.Count) { $bad -join ',' } else { '无' })))

$originMain = (& $git -C $Repo ls-remote origin refs/heads/main) -split "`t" | Select-Object -First 1
$githubMain = (& $git -C $Repo ls-remote github refs/heads/main) -split "`t" | Select-Object -First 1
$originMain = ($originMain | Out-String).Trim()
$githubMain = ($githubMain | Out-String).Trim()
$threeOk = ($head -eq $originMain) -and ($head -eq $githubMain)
Gate 'G5' '三端 main 一致' $threeOk ("local=$head origin=$originMain github=$githubMain")
Say ''
Say ("RESULT: PASS=$script:pass FAIL=$script:fail")
$lines | Set-Content -LiteralPath (Join-Path $logDir 'SELFCHECK.log') -Encoding UTF8
@("HEAD=$head","origin/main=$originMain","github/main=$githubMain") | Set-Content -LiteralPath (Join-Path $logDir 'THREE_END.txt') -Encoding UTF8
if ($script:fail -gt 0) { exit 1 }
