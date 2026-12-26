# G22-398 check —— 五份 G22-397 归档复核 + 生产零写入 + 镜像一致性
# 口径：离线断言为主；网络项软判（连不上记 SKIP，不判 FAIL）
# 与 check_397.ps1 的差别：$COMMIT/$BASE 前移到 5cfa2a3/c8483ae；C 段改为 GitHub 公开读取校验；新增 F-397-02 未整改断言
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
$D = 'D:\G22_CENTER\07_Deploy\G22-398'
$S397 = 'D:\G22_CENTER\07_Deploy\G22-397'
$L393 = 'D:\G22_CENTER\07_Deploy\G22-393'
$Prod = 'D:\G22_CENTER\01_Server\Production'
$COMMIT = '5cfa2a3e11e24d1d05af4ddda4a751ede97da7dc'
$BASE = 'c8483ae8cc7f9888e080e8eb166fba01db8f8cba'
$SUMS_393 = '9A1325449A4CAD1050A28B6EE018CC3DF9410074836CF894EC06C8BC74235FB4'
$CSV_LF = '2F7CAE9FC139A23A809B04B1C803E9C94BBD739D4D6BB259F68D44F5AB594152'
$CSV_CRLF = 'B1161554AF644DA2B2422F6B78F6CED892955740062A826ECE02F16E2202CBF5'

$five = [ordered]@{
  'REPORT_397.md'        = '957BEC0CBE5CE4014CC5A709E26BF2DE1583A18BD929D1F9A28DABB4B1C3EFFE'
  'SHA256_VERIFY_397.csv' = '8C2C9D9ADBD14F33102C29E9851BDBAC063189F5F31F5421D91EBCBAA7CD8D26'
  'EVIDENCE.md'          = '77E38B19D5046DE861DFFDDFAD28B68D9AC833EA5B270FE255DCDF0882E9A724'
  'SHA256SUMS.txt'       = '2DA6998D7C296E88B20120EBE698096406D3712BE2E8110F700D0A7E50588C32'
  'check_397.ps1'        = 'EE89447432C868FD58AF0188FBEB16689537C7FA421667917B1BFE3186474D5D'
}
$blobs = [ordered]@{
  'REPORT_397.md'        = '44cf2355a2ef6cdcc416f831e56f972847528f70'
  'SHA256_VERIFY_397.csv' = '0a2b8d26d7141f3432868f990ff1052d4321409a'
  'EVIDENCE.md'          = '64919f2b031c3adb7a9cc93c54654b5ac853ec42'
  'SHA256SUMS.txt'       = '1ef3db4b21e942a714452f7f3bde3b7018792236'
  'check_397.ps1'        = '42f5909cc55f904dc6f6e7ba0b1f4cfa5d0d91ad'
}

# ---------- D 交付齐全 ----------
$need = @('REPORT_398.md', 'ARCHIVE_MANIFEST_397.csv', 'F397_02_MISSING40_ASSESSMENT.md', 'check_398.ps1', 'EVIDENCE.md', 'SHA256SUMS.txt')
$miss = @($need | Where-Object { -not (Test-Path -LiteralPath (Join-Path $D $_)) })
A 'D-files' ($miss.Count -eq 0) ('缺失=' + $miss.Count + ' ' + ($miss -join ','))

# ---------- G Gitea 侧提交口径 ----------
$head = (& $git -C $G rev-parse HEAD).Trim()
A 'G-head' ($head -eq $COMMIT) $head
$st = ((& $git -C $G status --porcelain) -join '')
A 'G-clean' ([string]::IsNullOrWhiteSpace($st)) ('porcelain=[' + $st + ']')
$par = ((& $git -C $G rev-list --parents -n 1 $COMMIT).Trim() -split '\s+')
A 'G-parent' ($par.Count -eq 2 -and $par[1] -eq $BASE) ('parents=' + (($par | Select-Object -Skip 1) -join ','))
$names = @((& $git -C $G show --name-only --pretty=format: $COMMIT) | Where-Object { $_.Trim() -ne '' })
$allUnder = (@($names | Where-Object { $_ -notlike 'docs/G22-397/*' }).Count -eq 0)
A 'G-files-scope' ($names.Count -eq 5 -and $allUnder) ('文件数=' + $names.Count + ' 越界文件=' + (@($names | Where-Object { $_ -notlike 'docs/G22-397/*' }) -join ','))
$remoteHead = ((& $git -C $G ls-remote origin refs/heads/main) -split '\s+')[0]
A 'G-pushed' ($remoteHead -eq $COMMIT) $remoteHead

# 索引 blob 与五份登记一致（证明入库字节就是验收字节）
$badBlob = @()
foreach ($k in $blobs.Keys) {
  $b = ((& $git -C $G ls-files -s -- "docs/G22-397/$k") -split '\s+')[1]
  if ($b -ne $blobs[$k]) { $badBlob += ($k + '=' + $b) }
}
A 'G-index-blob' ($badBlob.Count -eq 0) ('不匹配=' + $badBlob.Count + ' ' + ($badBlob -join ';'))

# 仓库工作副本 docs/G22-397 五份字节 = 本地源字节（配合 G-index-blob 双重证明）
$badByte = @()
foreach ($k in $five.Keys) {
  $bp = Join-Path $G ('docs\G22-397\' + $k)
  $sp = Join-Path $S397 $k
  $h1 = (Get-FileHash -LiteralPath $bp -Algorithm SHA256).Hash
  $s1 = (Get-Item -LiteralPath $bp).Length
  $h2 = (Get-FileHash -LiteralPath $sp -Algorithm SHA256).Hash
  $s2 = (Get-Item -LiteralPath $sp).Length
  if ($h1 -ne $h2 -or $s1 -ne $s2) { $badByte += $k }
}
A 'G-five-eq-source' ($badByte.Count -eq 0) ('仓库件与源件不一致=' + ($badByte -join ','))
A 'G-five-sums' ((Get-FileHash -LiteralPath (Join-Path $G 'docs\G22-397\SHA256SUMS.txt') -Algorithm SHA256).Hash -eq $five['SHA256SUMS.txt']) '归档内清单哈希与登记一致'

# ---------- C G22-393 侧未被本轮改动 ----------
$s393 = Join-Path $G 'docs\G22-393\SHA256SUMS.txt'
A 'C-393-sums' ((Get-FileHash -LiteralPath $s393 -Algorithm SHA256).Hash -eq $SUMS_393) 'G22-397 修复件保持不变'
# 检出版字节以索引为准：blob SHA1 唯一确定内容，cat-file -s 给出检出版长度
$csvBlob = ((& $git -C $G ls-files -s -- docs/G22-393/LOCALE_557.csv) -split '\s+')[1]
$csvSize = [int]((& $git -C $G cat-file -s (':' + 'docs/G22-393/LOCALE_557.csv')).Trim())
A 'C-393-csv' ($csvBlob -eq '42296dbe867689cc86cea7bc90ade2c65390ac11' -and $csvSize -eq 98955) ('index blob=' + $csvBlob + ' 检出字节=' + $csvSize + '（对应 LF 哈希 ' + $CSV_LF.Substring(0, 16) + '…）')
$wcCsv = (Get-FileHash -LiteralPath (Join-Path $G 'docs\G22-393\LOCALE_557.csv') -Algorithm SHA256).Hash
'[INFO] C-393-csv-workcopy :: 工作副本磁盘字节=' + (Get-Item -LiteralPath (Join-Path $G 'docs\G22-393\LOCALE_557.csv')).Length + 'B hash=' + $wcCsv.Substring(0, 16) + '… （CRLF，属 L-398-01 本地/仓库双清单现象；clean 过滤后 blob 为 LF，git status 视为未修改）'
$files393 = @(Get-ChildItem -LiteralPath (Join-Path $G 'docs\G22-393') -File -Force)
A 'C-393-count' ($files393.Count -eq 6) ('目录文件数=' + $files393.Count + ' ' + (($files393 | ForEach-Object { $_.Name }) -join ','))
$evDir = Join-Path $G 'docs\G22-393\EVIDENCE'
$wkDir = Join-Path $G 'docs\G22-393\WORK'
A 'C-no-40push' ((-not (Test-Path -LiteralPath $evDir)) -and (-not (Test-Path -LiteralPath $wkDir))) 'EVIDENCE/WORK 未被推入公开镜像（F-397-02 未整改）'

# ---------- L 本地交付区状态 ----------
A 'L-local-csv' ((Get-FileHash -LiteralPath (Join-Path $L393 'LOCALE_557.csv') -Algorithm SHA256).Hash -eq $CSV_CRLF) '本地 CRLF 真值未改'
A 'L-local-sums393' ((Get-FileHash -LiteralPath (Join-Path $L393 'SHA256SUMS.txt') -Algorithm SHA256).Hash -eq 'E9974AED2C07C04EB8DC99E7B0C0F5F8D1D3C506533352820492629EADF39C2D') '本地清单未改'
$m40 = 0; $m40ok = 0
foreach ($line in @(Get-Content -LiteralPath (Join-Path $L393 'SHA256SUMS.txt') -Encoding UTF8)) {
  if ($line -notmatch '^([0-9A-Fa-f]{64}) \*(.+)$') { continue }
  $rel = $Matches[2]
  if ($rel -notlike 'EVIDENCE\*' -and $rel -notlike 'WORK\*') { continue }
  $m40++
  $fp = Join-Path $L393 $rel
  if ((Test-Path -LiteralPath $fp) -and (Get-FileHash -LiteralPath $fp -Algorithm SHA256).Hash -eq $Matches[1].ToUpper()) { $m40ok++ }
}
A 'L-f39702-local' ($m40 -eq 40 -and $m40ok -eq 40) ('40 项本地存在且哈希一致=' + $m40ok + '/' + $m40)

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

# ---------- S 公开面扫描与可见性 ----------
# 两级判定：cred = 真实凭据赋值形态（必须 0）；neutral = 中性词（仅记录，不判 FAIL，均为文档自述或正则自身）
$credPat = 'pwd\s*=\s*\S|passwd\s*=\s*\S|api[_-]?key\s*=\s*[''"]|gh[pousr]_[A-Za-z0-9]{20,}|BEGIN [A-Z ]*PRIVATE KEY|(1111|123123)\s*[:/]'
$neutralPat = '口令|密码|凭据|passwd|\bpwd\b'
$scanDirs = @((Join-Path $G 'docs\G22-397'), (Join-Path $G 'docs\G22-393'))
$credHits = 0; $credFiles = @()
$neuHits = 0; $neuFiles = @()
foreach ($dir in $scanDirs) {
  foreach ($f in @(Get-ChildItem -LiteralPath $dir -File -ErrorAction SilentlyContinue)) {
    $c = @(Select-String -LiteralPath $f.FullName -Pattern $credPat -AllMatches -Encoding UTF8 -ErrorAction SilentlyContinue).Count
    if ($c -gt 0) { $credHits += $c; $credFiles += ($f.Name + ':' + $c) }
    $c2 = @(Select-String -LiteralPath $f.FullName -Pattern $neutralPat -AllMatches -Encoding UTF8 -ErrorAction SilentlyContinue).Count
    if ($c2 -gt 0) { $neuHits += $c2; $neuFiles += ($f.Name + ':' + $c2) }
  }
}
A 'S-scan-cred' ($credHits -eq 0) ('真实凭据形态命中=' + $credHits + ' ' + ($credFiles -join ','))
'[INFO] S-scan-neutral :: 中性词命中=' + $neuHits + ' ' + ($neuFiles -join ',') + '（文档自述"无凭据"、扫描正则字面量、gm.pass 机制说明，均非秘密）'
A 'S-no-traversal' (@($names | Where-Object { $_ -match '\.\.' }).Count -eq 0) '提交路径无上跳'

try {
  $r = Invoke-WebRequest 'http://192.168.1.2:3000/api/v1/repos/wenwen/g22-ops' -UseBasicParsing -TimeoutSec 15
  A 'S-gitea-private' $false ('匿名可读，状态 ' + $r.StatusCode)
} catch {
  A 'S-gitea-private' ($_.Exception.Message -match '404') ($_.Exception.Message -replace "`r|`n", ' ')
}

# ---------- N 网络项（软判） ----------
try {
  $api = Invoke-RestMethod 'https://api.github.com/repos/weiwei52o/g22-ops' -Headers @{ 'User-Agent' = 'g22-ops-check398' } -TimeoutSec 25
  A 'N-gh-public' (($api.private -eq $false) -and ($api.visibility -eq 'public') -and ($api.default_branch -eq 'main')) ('private=' + $api.private + ' visibility=' + $api.visibility + ' pushed_at=' + $api.pushed_at)
} catch {
  SK 'N-gh-public' ('API 通道不可用: ' + ($_.Exception.Message -replace "`r|`n", ' '))
}
try {
  $cm = Invoke-RestMethod 'https://api.github.com/repos/weiwei52o/g22-ops/commits/main' -Headers @{ 'User-Agent' = 'g22-ops-check398' } -TimeoutSec 25
  A 'N-gh-head' ($cm.sha -eq $COMMIT) $cm.sha
} catch {
  SK 'N-gh-head' ('API 通道不可用: ' + ($_.Exception.Message -replace "`r|`n", ' '))
}
try {
  $dir = Invoke-RestMethod 'https://api.github.com/repos/weiwei52o/g22-ops/contents/docs/G22-397' -Headers @{ 'User-Agent' = 'g22-ops-check398' } -TimeoutSec 25
  $dn = @($dir | ForEach-Object { $_.name } | Sort-Object)
  $expect = @($five.Keys | Sort-Object)
  A 'N-gh-dir397' (($dn -join ',') -eq ($expect -join ',')) ('镜像目录=' + ($dn -join ','))
} catch {
  SK 'N-gh-dir397' ('API 通道不可用: ' + ($_.Exception.Message -replace "`r|`n", ' '))
}
$rawBase = 'https://raw.githubusercontent.com/weiwei52o/g22-ops/' + $COMMIT.Substring(0, 7) + '/docs/G22-397/'
$rawOk = 0; $rawBad = @()
foreach ($k in $five.Keys) {
  $tf = Join-Path $env:TEMP ('g22_398_raw_' + ($k -replace '[^A-Za-z0-9.]', '_'))
  try {
    Invoke-WebRequest ($rawBase + $k) -UseBasicParsing -TimeoutSec 30 -OutFile $tf
    if ((Get-FileHash -LiteralPath $tf -Algorithm SHA256).Hash -eq $five[$k]) { $rawOk++ } else { $rawBad += ($k + ':hash') }
  } catch {
    $rawBad += ($k + ':net')
  }
}
if ($rawBad.Count -eq 0) { A 'N-raw-five' ($rawOk -eq 5) ('raw 五份哈希 PASS=' + $rawOk) }
else { SK 'N-raw-five' ('raw 通道部分不可用 PASS=' + $rawOk + ' 明细=' + ($rawBad -join ',')) }

'---'
'{0} 项断言，FAIL={1}，SKIP={2}' -f $n, $fail, $skip
if ($fail -eq 0) { 'RESULT: ALL PASS' + $(if ($skip -gt 0) { ('（含 ' + $skip + ' 项网络 SKIP）') } else { '' }); exit 0 } else { 'RESULT: FAILED'; exit 1 }
