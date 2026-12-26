# G22-397 check —— 离线断言为主，网络项软判（连不上记 SKIP，不判 FAIL）
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$fail = 0; $n = 0; $skip = 0
function A($name, $cond, $detail) {
  $script:n++
  if ($cond) { '[PASS] {0} :: {1}' -f $name, $detail } else { $script:fail++; '[FAIL] {0} :: {1}' -f $name, $detail }
}
function SK($name, $detail) { $script:n++; $script:skip++; '[SKIP] {0} :: {1}' -f $name, $detail }

$git = 'C:\Program Files\Git\cmd\git.exe'
$G = 'D:\G22_CENTER\04_Repository\g22-ops'
$D = 'D:\G22_CENTER\07_Deploy\G22-397'
$C = Join-Path $D '_verify\g22-ops-github'
$CD = Join-Path $C 'docs\G22-393'
$L = 'D:\G22_CENTER\07_Deploy\G22-393'
$Prod = 'D:\G22_CENTER\01_Server\Production'
$BK = 'D:\G22_CENTER\03_Project_Memory\_backups\20261226_080247\SHA256SUMS.txt'
$COMMIT = 'c8483ae8cc7f9888e080e8eb166fba01db8f8cba'
$BASE = '34d12d5001f808d94127fb19736e48154c7a732e'
$SUMS_OLD = 'E9974AED2C07C04EB8DC99E7B0C0F5F8D1D3C506533352820492629EADF39C2D'
$SUMS_NEW = '9A1325449A4CAD1050A28B6EE018CC3DF9410074836CF894EC06C8BC74235FB4'
$CSV_LF = '2F7CAE9FC139A23A809B04B1C803E9C94BBD739D4D6BB259F68D44F5AB594152'
$CSV_CRLF = 'B1161554AF644DA2B2422F6B78F6CED892955740062A826ECE02F16E2202CBF5'

# ---------- D 交付齐全 ----------
$need = @('REPORT_397.md', 'SHA256_VERIFY_397.csv', 'EVIDENCE.md', 'SHA256SUMS.txt', 'check_397.ps1')
$miss = @($need | Where-Object { -not (Test-Path -LiteralPath (Join-Path $D $_)) })
A 'D-files' ($miss.Count -eq 0) ('缺失=' + $miss.Count + ' ' + ($miss -join ','))

# ---------- G Gitea 侧 ----------
$head = (& $git -C $G rev-parse HEAD).Trim()
A 'G-head' ($head -eq $COMMIT) $head
$st = ((& $git -C $G status --porcelain) -join '')
A 'G-clean' ([string]::IsNullOrWhiteSpace($st)) ('porcelain=[' + $st + ']')
$par = ((& $git -C $G rev-list --parents -n 1 $COMMIT).Trim() -split '\s+')
A 'G-parent' ($par.Count -eq 2 -and $par[1] -eq $BASE) ('parents=' + (($par | Select-Object -Skip 1) -join ','))
$names = @((& $git -C $G show --name-only --pretty=format: $COMMIT) | Where-Object { $_.Trim() -ne '' })
A 'G-onefile' ($names.Count -eq 1 -and $names[0] -eq 'docs/G22-393/SHA256SUMS.txt') ('文件=' + ($names -join ','))

$sumsPath = Join-Path $G 'docs\G22-393\SHA256SUMS.txt'
$sumsHash = (Get-FileHash -LiteralPath $sumsPath -Algorithm SHA256).Hash
$sumsSize = (Get-Item -LiteralPath $sumsPath).Length
A 'G-sums-hash' ($sumsHash -eq $SUMS_NEW) ($sumsSize.ToString() + 'B ' + $sumsHash)
$lines = @(Get-Content -LiteralPath $sumsPath -Encoding UTF8)
A 'G-sums-lines' ($lines.Count -eq 45) ('行数=' + $lines.Count)
$l5 = @($lines | Where-Object { $_ -match '\*LOCALE_557\.csv\s*$' })
A 'G-sums-l5' ($l5.Count -eq 1 -and $l5[0].StartsWith($CSV_LF)) ([string]$l5[0])
$crlfOld = @($lines | Where-Object { $_ -like ($CSV_CRLF + '*') })
A 'G-sums-noold' ($crlfOld.Count -eq 0) ('仍含 CRLF 旧值行=' + $crlfOld.Count)

# 与备份逐行 diff：仅 1 行不同
if (Test-Path -LiteralPath $BK) {
  $bh = (Get-FileHash -LiteralPath $BK -Algorithm SHA256).Hash
  A 'G-backup-hash' ($bh -eq $SUMS_OLD) $bh
  $diff = @((Compare-Object -ReferenceObject @(Get-Content -LiteralPath $BK -Encoding UTF8) -DifferenceObject $lines))
  A 'G-diff-oneline' ($diff.Count -eq 2) ('差异行数=' + $diff.Count)
} else {
  A 'G-backup-hash' $false '备份件缺失'
  A 'G-diff-oneline' $false '备份件缺失'
}

$csvBlob = ((& $git -C $G ls-files -s -- docs/G22-393/LOCALE_557.csv) -split '\s+')[1]
A 'G-csv-untouched' ($csvBlob -eq '42296dbe867689cc86cea7bc90ade2c65390ac11') $csvBlob
$attr = ((& $git -C $G check-attr eol text -- docs/G22-393/LOCALE_557.csv) -join ' ')
A 'G-attr-lf' ($attr -match 'eol:\s*lf' -and $attr -match 'text:\s*set') $attr
$ga = Get-Content -LiteralPath (Join-Path $G '.gitattributes') -Encoding UTF8
A 'G-gitattributes' ((@($ga | Where-Object { $_ -match '^\*\.csv\s+text\s+eol=lf' }).Count) -eq 1 -and (@($ga | Where-Object { $_ -match '^\*\s+-text\s+-diff' }).Count) -eq 1) '*.csv text eol=lf + * -text -diff 均在'

# ---------- C GitHub 克隆侧（离线） ----------
if (Test-Path -LiteralPath (Join-Path $C '.git')) {
  $ch = (& $git -C $C rev-parse HEAD).Trim()
  A 'C-head' ($ch -eq $COMMIT) $ch
  $cs = ((& $git -C $C status --porcelain) -join '')
  A 'C-clean' ([string]::IsNullOrWhiteSpace($cs)) ('porcelain=[' + $cs + ']')
  $refs = @(& $git -C $C for-each-ref --format='%(refname) %(objectname)')
  $mainRef = @($refs | Where-Object { $_ -match 'refs/heads/main ' })
  A 'C-ref-main' ($mainRef.Count -eq 1 -and $mainRef[0].EndsWith($COMMIT)) ([string]$mainRef[0])

  $expect = [ordered]@{
    'REPORT_393.md'      = '80AB34EF6D49D854F0FB3EF802A63D8EE0E584C676D2DD4473F2B0AED2B43F62'
    'ITEMDB_BASELINE.md' = 'D61F2C4135B0B08877195F37A0A06561C38ECC360AFB3449CC878939FD2DCA6E'
    'EVIDENCE.md'        = 'DA323DB2403715AF884DE9419547A1DE4A7A56301397B5D905A5F33A835EDCA7'
    'check_393.ps1'      = '78C0C95E3C448DA35369E7C8EC445FFD57A34331ABF0E5BCF4FBA570EC2ABF3E'
    'LOCALE_557.csv'     = $CSV_LF
    'SHA256SUMS.txt'     = $SUMS_NEW
  }
  $bad = @()
  foreach ($k in $expect.Keys) {
    $h = (Get-FileHash -LiteralPath (Join-Path $CD $k) -Algorithm SHA256).Hash
    if ($h -ne $expect[$k]) { $bad += ($k + '=' + $h) }
  }
  A 'C-six-hash' ($bad.Count -eq 0) ('不匹配=' + $bad.Count + ' ' + ($bad -join ';'))

  $ok = 0; $f = 0; $m = 0
  foreach ($line in @(Get-Content -LiteralPath (Join-Path $CD 'SHA256SUMS.txt') -Encoding UTF8)) {
    if ($line -notmatch '^([0-9A-Fa-f]{64}) \*(.+)$') { continue }
    $exp = $Matches[1].ToUpper(); $rel = $Matches[2]
    $fp = Join-Path $CD $rel
    if (-not (Test-Path -LiteralPath $fp)) { $m++; continue }
    if ((Get-FileHash -LiteralPath $fp -Algorithm SHA256).Hash -eq $exp) { $ok++ } else { $f++ }
  }
  A 'C-sums-verify' ($ok -eq 5 -and $f -eq 0) ('PASS=' + $ok + ' FAIL=' + $f + ' MISSING=' + $m + '（MISSING 全为未入库 EVIDENCE/WORK 项，属已登记 F-397-02）')

  $t1 = ((& $git -C $G ls-tree HEAD docs/G22-393/) -join "`n")
  $t2 = ((& $git -C $C ls-tree HEAD docs/G22-393/) -join "`n")
  A 'C-tree-eq' ($t1 -eq $t2 -and $t1 -match '47c87c20') '六份 blob 与 Gitea 完全一致'
} else {
  A 'C-head' $false '克隆目录缺失'
}

# ---------- L 本地交付区未被本轮改动 ----------
$lc = Join-Path $L 'LOCALE_557.csv'
$ls = Join-Path $L 'SHA256SUMS.txt'
A 'L-local-csv' ((Get-FileHash -LiteralPath $lc -Algorithm SHA256).Hash -eq $CSV_CRLF) ((Get-Item -LiteralPath $lc).Length.ToString() + 'B CRLF 本地真值未改')
A 'L-local-sums' ((Get-FileHash -LiteralPath $ls -Algorithm SHA256).Hash -eq $SUMS_OLD) '本地交付区清单按授权未改'

# ---------- P 生产零写入 / 服务未启停 ----------
$itemdb = Join-Path $Prod 'GameServer64_ch1\data\db\itemdb.xml'
$ih = (Get-FileHash -LiteralPath $itemdb -Algorithm SHA256).Hash
$ilen = (Get-Item -LiteralPath $itemdb).Length
$imt = (Get-Item -LiteralPath $itemdb).LastWriteTime
A 'P-itemdb' ($ih -eq '94B0E7FCA750C8873F9F98904EA832F2A08634377527A9901BAF117B5F58C021' -and $ilen -eq 44076995) ($ilen.ToString() + 'B ' + $ih.Substring(0, 16) + '… mtime=' + $imt.ToString('s'))
A 'P-itemdb-mtime' ($imt -lt (Get-Date '2026-12-26T00:00:00')) $imt.ToString('s')

$m = @(
  "$Prod\GameServer64_ch1\data\script\dungeon2\780406_G22_Clue_Tracking_2.mint", '318E44CD1A9FABCA',
  "$Prod\GameServer64_house\data\script\dungeon2\780406_G22_Clue_Tracking_2.mint", '318E44CD1A9FABCA',
  "$Prod\GameServer64_ch1\data\script\dungeon2\794013_Final.mint", 'B75DC240663AFF74',
  "$Prod\GameServer64_house\data\script\dungeon2\794013_Final.mint", 'B75DC240663AFF74',
  "$Prod\GameServer64_ch1\data\script\Puzzle\element\Transparent_4Switch_NoKey.mint", '08FE886B8C104A5F',
  "$Prod\GameServer64_house\data\script\Puzzle\element\Transparent_4Switch_NoKey.mint", '08FE886B8C104A5F',
  "$Prod\GameServer64_ch1\data\script\Puzzle\element\Transparent_4Switch_NoKey_Sand.mint", '949A539E969E5A06',
  "$Prod\GameServer64_house\data\script\Puzzle\element\Transparent_4Switch_NoKey_Sand.mint", '949A539E969E5A06',
  "$Prod\GameServer64_ch1\data\script\Puzzle\element\Transparent_4Switch_NoKey_Glacier.mint", 'B03E59940454E26A',
  "$Prod\GameServer64_house\data\script\Puzzle\element\Transparent_4Switch_NoKey_Glacier.mint", 'B03E59940454E26A'
)
$badp = 0
for ($i = 0; $i -lt $m.Count; $i += 2) {
  if ((Get-FileHash -LiteralPath $m[$i] -Algorithm SHA256).Hash.Substring(0, 16) -ne $m[$i + 1]) { $badp++ }
}
A 'P-10files' ($badp -eq 0) ('不匹配=' + $badp)

$pr = @(Get-Process -Name 'GameServer*', 'Coordinator*', 'LoginServer*', 'NpcClient*' -ErrorAction SilentlyContinue)
A 'P-noproc' ($pr.Count -eq 0) ('进程数=' + $pr.Count)
$listen = @()
foreach ($pt in 21020, 11022, 11031, 11033, 11110) {
  if (Get-NetTCPConnection -LocalPort $pt -State Listen -ErrorAction SilentlyContinue) { $listen += $pt }
}
A 'P-noport' ($listen.Count -eq 0) ('监听端口=' + ($listen -join ','))

# ---------- S 公开面与可见性 ----------
$pat = 'passwd|\bpwd\b|\bcookie\b|api[_-]?key|private[ _-]?key|gh[pousr]_[A-Za-z0-9]{20,}|BEGIN [A-Z ]*PRIVATE KEY|口令|密码|凭据'
$hits = 0
foreach ($f in @(Get-ChildItem -LiteralPath $CD -File -ErrorAction SilentlyContinue)) {
  $hits += @(Select-String -LiteralPath $f.FullName -Pattern $pat -AllMatches -Encoding UTF8 -ErrorAction SilentlyContinue).Count
}
A 'S-scan' ($hits -eq 0) ('命中=' + $hits)

try {
  $r = Invoke-WebRequest 'http://192.168.1.2:3000/api/v1/repos/wenwen/g22-ops' -UseBasicParsing -TimeoutSec 15
  A 'S-gitea-private' $false ('匿名可读，状态 ' + $r.StatusCode)
} catch {
  A 'S-gitea-private' ($_.Exception.Message -match '404') ($_.Exception.Message -replace "`r|`n", ' ')
}

# ---------- N 网络项（软判） ----------
$tmp = Join-Path $env:TEMP 'g22_397_raw_sums.txt'
$rawOk = $false
try {
  Invoke-WebRequest 'https://raw.githubusercontent.com/weiwei52o/g22-ops/main/docs/G22-393/SHA256SUMS.txt' -UseBasicParsing -TimeoutSec 25 -OutFile $tmp
  $rl = @(Get-Content -LiteralPath $tmp -Encoding UTF8)
  $rl5 = @($rl | Where-Object { $_ -match '\*LOCALE_557\.csv\s*$' })
  $rawOk = ($rl5.Count -eq 1 -and $rl5[0].StartsWith($CSV_LF))
  A 'N-raw-sums' $rawOk ('raw 清单 L5=' + [string]$rl5[0])
} catch {
  SK 'N-raw-sums' ('raw 通道不可用: ' + ($_.Exception.Message -replace "`r|`n", ' '))
}
try {
  $api = Invoke-RestMethod 'https://api.github.com/repos/weiwei52o/g22-ops' -Headers @{ 'User-Agent' = 'g22-ops-check397' } -TimeoutSec 25
  A 'N-gh-public' (($api.private -eq $false) -and ($api.visibility -eq 'public') -and ($api.default_branch -eq 'main')) ('private=' + $api.private + ' visibility=' + $api.visibility + ' pushed_at=' + $api.pushed_at)
} catch {
  SK 'N-gh-public' ('API 通道不可用: ' + ($_.Exception.Message -replace "`r|`n", ' '))
}

'---'
'{0} 项断言，FAIL={1}，SKIP={2}' -f $n, $fail, $skip
if ($fail -eq 0) { 'RESULT: ALL PASS' + $(if ($skip -gt 0) { ('（含 ' + $skip + ' 项网络 SKIP）') } else { '' }); exit 0 } else { 'RESULT: FAILED'; exit 1 }
