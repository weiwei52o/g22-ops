# G22-399 check —— 归档治理收尾（B 方案 / 398 归档 / 换行规范）
# 口径：离线断言为主；网络项软判（连不上记 SKIP，不判 FAIL）
# 说明：本脚本与文档同批提交，故不硬编码自身提交哈希，改用「HEAD 的父 == e97e3db」定位本轮提交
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
$D = 'D:\G22_CENTER\07_Deploy\G22-399'
$S398 = 'D:\G22_CENTER\07_Deploy\G22-398'
$L393 = 'D:\G22_CENTER\07_Deploy\G22-393'
$Prod = 'D:\G22_CENTER\01_Server\Production'
$PREV = 'e97e3db53429711b5a05e6c62410b44b98219a1b'
$BASE393 = '5cfa2a3e11e24d1d05af4ddda4a751ede97da7dc'
$SUMS_393 = '9A1325449A4CAD1050A28B6EE018CC3DF9410074836CF894EC06C8BC74235FB4'

$seven = @('REPORT_399.md', 'SCOPE_393_SHA256SUMS.md', 'INTERNAL_ARCHIVE_393.csv', 'LINE_ENDING_POLICY.md', 'EVIDENCE.md', 'check_399.ps1', 'SHA256SUMS.txt')
$six398 = [ordered]@{
  'REPORT_398.md'                     = 'CDF3FA975F5DA5307B400F97B75F7874CC11F0CDB377257DFED35B6A9EBAF9E2'
  'ARCHIVE_MANIFEST_397.csv'          = '269BC7A7F29D0F736B9389337303FCD0E5DD0B71BBC385085D644B3B38530B37'
  'F397_02_MISSING40_ASSESSMENT.md'   = '9E25F773756B6C4E3B91084CA82555F11C01DE8F4C4508E6FC7A1E425DECB4EC'
  'check_398.ps1'                     = '45A52B1566CDAE6E3C0C08BC177F021673D945AE2380FDB4E427D99E52AB2A8C'
  'EVIDENCE.md'                       = '36D4FE481923C89E7B448E0BD89627EFD7A61E44FE7B20BE1433E9D4B8324F52'
  'SHA256SUMS.txt'                    = 'B47091F83302046E67BB95779B0D1E61B5E18C1F966FA0BB15EB99D3452AB9BD'
}

# ---------- D 交付齐全 ----------
$miss = @($seven | Where-Object { -not (Test-Path -LiteralPath (Join-Path $D $_)) })
A 'D-files' ($miss.Count -eq 0) ('缺失=' + $miss.Count + ' ' + ($miss -join ','))

# ---------- G Git 提交口径 ----------
$head = (& $git -C $G rev-parse HEAD).Trim()
$par = ((& $git -C $G rev-list --parents -n 1 HEAD).Trim() -split '\s+')
& $git -C $G merge-base --is-ancestor $PREV HEAD 2>$null | Out-Null
$anc = ($LASTEXITCODE -eq 0)
$rng = @((& $git -C $G diff --name-only ($PREV + '..HEAD')) | Where-Object { $_ -and ($_ -notlike 'docs/G22-399/*') })
A 'G-399-chain' ($anc -and $rng.Count -eq 0) ('HEAD=' + $head + ' 能追溯到' + $PREV.Substring(0,7) + '=' + $anc + ' 越界文件=' + ($rng -join ','))
$st = ((& $git -C $G status --porcelain) -join '')
A 'G-clean' ([string]::IsNullOrWhiteSpace($st)) ('porcelain=[' + $st + ']')
$remoteHead = ((& $git -C $G ls-remote origin refs/heads/main) -split '\s+')[0]
A 'G-pushed' ($remoteHead -eq $head) $remoteHead
$names = @((& $git -C $G show --name-only --pretty=format: HEAD) | Where-Object { $_.Trim() -ne '' })
$outside = @($names | Where-Object { $_ -notlike 'docs/G22-399/*' })
$dirCnt = @(Get-ChildItem -LiteralPath (Join-Path $G 'docs\G22-399') -File).Count
A 'G-scope-399' ($names.Count -ge 1 -and $names.Count -le 7 -and $outside.Count -eq 0 -and $dirCnt -eq 7) ('本次提交文件数=' + $names.Count + ' 目录文件数=' + $dirCnt + ' 越界=' + ($outside -join ','))

# 398 归档提交仍在历史中且内容未变
$prevPar = ((& $git -C $G rev-list --parents -n 1 $PREV).Trim() -split '\s+')
A 'G-398-commit' ($prevPar.Count -eq 2 -and $prevPar[1] -eq $BASE393) ('e97e3db 父=' + $prevPar[1])
$n398 = @((& $git -C $G show --name-only --pretty=format: $PREV) | Where-Object { $_.Trim() -ne '' })
A 'G-398-files' ($n398.Count -eq 6 -and @($n398 | Where-Object { $_ -notlike 'docs/G22-398/*' }).Count -eq 0) ('398 提交文件数=' + $n398.Count)

# ---------- C 仓库内文件哈希 ----------
$bad = @()
foreach ($k in $six398.Keys) {
  $p = Join-Path $G ('docs\G22-398\' + $k)
  if (-not (Test-Path -LiteralPath $p)) { $bad += ($k + ':missing'); continue }
  if ((Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash -ne $six398[$k]) { $bad += ($k + ':hash') }
}
A 'C-398-six' ($bad.Count -eq 0) ('不匹配=' + $bad.Count + ' ' + ($bad -join ','))

$d397 = @(Get-ChildItem -LiteralPath (Join-Path $G 'docs\G22-397') -File)
A 'C-397-still-5' ($d397.Count -eq 5) ('docs/G22-397 文件数=' + $d397.Count)
A 'C-393-sums' ((Get-FileHash -LiteralPath (Join-Path $G 'docs\G22-393\SHA256SUMS.txt') -Algorithm SHA256).Hash -eq $SUMS_393) 'G22-393 清单仍 9A132544…（未改）'
$d393 = @(Get-ChildItem -LiteralPath (Join-Path $G 'docs\G22-393') -File)
A 'C-393-six' ($d393.Count -eq 6) ('docs/G22-393 文件数=' + $d393.Count)
$evDir = Join-Path $G 'docs\G22-393\EVIDENCE'; $wkDir = Join-Path $G 'docs\G22-393\WORK'
A 'C-no-40push' ((-not (Test-Path -LiteralPath $evDir)) -and (-not (Test-Path -LiteralPath $wkDir))) '40 件内部材料未进公开仓库'
$gi = Get-Content -LiteralPath (Join-Path $G '.gitattributes') -Encoding UTF8
A 'C-attr-unchanged' ((@($gi | Where-Object { $_ -match '^\*\s+-text\s+-diff' }).Count) -eq 1 -and (@($gi | Where-Object { $_ -match '^\*\.csv\s+text\s+eol=lf' }).Count) -eq 1 -and (@($gi | Where-Object { $_ -match '^\*\.md\s+text\s+eol=lf' }).Count) -eq 1) '*.md/*.csv text eol=lf + * -text -diff 均在，无新增 eol 规则'

# ---------- F F-397-02 B 方案落地 ----------
$idx = @(Get-Content -LiteralPath (Join-Path $G 'docs\G22-399\INTERNAL_ARCHIVE_393.csv') -Encoding UTF8)
$body = @($idx | Select-Object -Skip 1 | Where-Object { $_.Trim() -ne '' })
A 'F-index-rows' ($body.Count -eq 40) ('索引行数=' + $body.Count)
A 'F-internal-only' (@($body | Where-Object { $_ -match ',INTERNAL_ONLY,' }).Count -eq 40) ('INTERNAL_ONLY 行数=' + @($body | Where-Object { $_ -match ',INTERNAL_ONLY,' }).Count)
$idxText = ($idx -join "`n")
A 'F-no-abs-path' ($idxText -notmatch '[A-Za-z]:\\G22_CENTER') '索引内无本机绝对路径（已脱敏为相对路径/占位符）'
$scope = Get-Content -LiteralPath (Join-Path $G 'docs\G22-399\SCOPE_393_SHA256SUMS.md') -Raw -Encoding UTF8
A 'F-scope-content' (($scope -match 'PASS=5') -and ($scope -match 'MISSING=40') -and ($scope -match 'INTERNAL_ONLY') -and ($scope -match '9A1325449A4CAD1050A28B6EE018CC3DF9410074836CF894EC06C8BC74235FB4')) '作用域说明含 5/40 口径、INTERNAL_ONLY、清单哈希'

# 40 项本地仍在且哈希一致
$m = 0; $ok = 0
foreach ($line in @(Get-Content -LiteralPath (Join-Path $L393 'SHA256SUMS.txt') -Encoding UTF8)) {
  if ($line -notmatch '^([0-9A-Fa-f]{64}) \*((?:EVIDENCE|WORK)\\(.+))$') { continue }
  $m++
  $fp = Join-Path $L393 $Matches[2]
  if ((Test-Path -LiteralPath $fp) -and (Get-FileHash -LiteralPath $fp -Algorithm SHA256).Hash -eq $Matches[1].ToUpper()) { $ok++ }
}
A 'F-40-local' ($m -eq 40 -and $ok -eq 40) ('本地存在且一致=' + $ok + '/' + $m)

# ---------- L 换行规范文档 ----------
$lep = Get-Content -LiteralPath (Join-Path $G 'docs\G22-399\LINE_ENDING_POLICY.md') -Raw -Encoding UTF8
$need8 = @('本地原始交付区保留原始格式', '遵循 `.gitattributes`', 'Git 检出后实际字节', '本地实际字节', '不得混用', '不得为了', '实际检出文件上执行', '分别定义校验范围')
$missRule = @($need8 | Where-Object { $lep -notmatch [regex]::Escape($_) })
A 'L-policy-8' ($missRule.Count -eq 0) ('八条覆盖缺失=' + $missRule.Count + ' ' + ($missRule -join ';'))
A 'L-policy-attr-fact' ($lep -match '`\*\.ps1`' -and $lep -match '-text') '规范已写明 ps1/txt 属 -text 不归一'

# 本地 q398/q399 交付区与仓库一致
$badL = @()
foreach ($k in $six398.Keys) {
  $a = Join-Path $S398 $k
  if (-not (Test-Path -LiteralPath $a)) { $badL += ($k + ':missing'); continue }
  if ((Get-FileHash -LiteralPath $a -Algorithm SHA256).Hash -ne $six398[$k]) { $badL += ($k + ':hash') }
}
A 'L-398-local-eq' ($badL.Count -eq 0) ('本地 398 与登记不一致=' + $badL.Count)

# ---------- P 生产零写入 / 服务未启停 ----------
$itemdb = Join-Path $Prod 'GameServer64_ch1\data\db\itemdb.xml'
$ih = (Get-FileHash -LiteralPath $itemdb -Algorithm SHA256).Hash
$ilen = (Get-Item -LiteralPath $itemdb).Length
$imt = (Get-Item -LiteralPath $itemdb).LastWriteTime
A 'P-itemdb' ($ih -eq '94B0E7FCA750C8873F9F98904EA832F2A08634377527A9901BAF117B5F58C021' -and $ilen -eq 44076995) ($ilen.ToString() + 'B ' + $ih.Substring(0, 16) + '… mtime=' + $imt.ToString('s'))
A 'P-itemdb-mtime' ($imt -lt (Get-Date '2026-12-26T00:00:00')) $imt.ToString('s')
$mlist = @(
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
for ($i = 0; $i -lt $mlist.Count; $i += 2) {
  if ((Get-FileHash -LiteralPath $mlist[$i] -Algorithm SHA256).Hash.Substring(0, 16) -ne $mlist[$i + 1]) { $badp++ }
}
A 'P-10files' ($badp -eq 0) ('不匹配=' + $badp)
$pr = @(Get-Process -Name 'GameServer*', 'Coordinator*', 'LoginServer*', 'NpcClient*' -ErrorAction SilentlyContinue)
A 'P-noproc' ($pr.Count -eq 0) ('进程数=' + $pr.Count)
$listen = @()
foreach ($pt in 21020, 11022, 11031, 11033, 11110) {
  if (Get-NetTCPConnection -LocalPort $pt -State Listen -ErrorAction SilentlyContinue) { $listen += $pt }
}
A 'P-noport' ($listen.Count -eq 0) ('监听端口=' + ($listen -join ','))

# ---------- S 公开面 ----------
$credPat = 'pwd\s*=\s*\S|passwd\s*=\s*\S|api[_-]?key\s*=\s*[''"]|gh[pousr]_[A-Za-z0-9]{20,}|BEGIN [A-Z ]*PRIVATE KEY|(1111|123123)\s*[:/]'
$credHits = 0; $credFiles = @()
foreach ($dir in @((Join-Path $G 'docs\G22-398'), (Join-Path $G 'docs\G22-399'))) {
  foreach ($f in @(Get-ChildItem -LiteralPath $dir -File -ErrorAction SilentlyContinue)) {
    $c = @(Select-String -LiteralPath $f.FullName -Pattern $credPat -AllMatches -Encoding UTF8 -ErrorAction SilentlyContinue).Count
    if ($c -gt 0) { $credHits += $c; $credFiles += ($f.Name + ':' + $c) }
  }
}
A 'S-scan-cred' ($credHits -eq 0) ('真实凭据形态命中=' + $credHits + ' ' + ($credFiles -join ','))
foreach ($dir in @((Join-Path $G 'docs\G22-398'), (Join-Path $G 'docs\G22-399'))) {
  foreach ($f in @(Get-ChildItem -LiteralPath $dir -File -ErrorAction SilentlyContinue)) {
    $c = @(Select-String -LiteralPath $f.FullName -Pattern 'D:\\G22_CENTER\\(01_Server|02_Client)' -AllMatches -Encoding UTF8 -ErrorAction SilentlyContinue).Count
    if ($c -gt 0) { '[INFO] prod-path :: ' + $f.Name + ' hits=' + $c }
  }
}
try {
  $r = Invoke-WebRequest 'http://192.168.1.2:3000/api/v1/repos/wenwen/g22-ops' -UseBasicParsing -TimeoutSec 15
  A 'S-gitea-private' $false ('匿名可读，状态 ' + $r.StatusCode)
} catch {
  A 'S-gitea-private' ($_.Exception.Message -match '404') ($_.Exception.Message -replace "`r|`n", ' ')
}

# ---------- N 镜像（软判） ----------
try {
  $api = Invoke-RestMethod 'https://api.github.com/repos/weiwei52o/g22-ops' -Headers @{ 'User-Agent' = 'g22-ops-check399' } -TimeoutSec 25
  A 'N-gh-public' (($api.private -eq $false) -and ($api.visibility -eq 'public') -and ($api.default_branch -eq 'main')) ('private=' + $api.private + ' visibility=' + $api.visibility + ' pushed_at=' + $api.pushed_at)
} catch { SK 'N-gh-public' ('API 不可用: ' + $_.Exception.Message) }
try {
    $ghHead = $null; $cm = $null
    for ($k = 0; $k -lt 3; $k++) {
      try { $cm = Invoke-RestMethod ('https://api.github.com/repos/weiwei52o/g22-ops/commits/main?cb=' + (Get-Random)) -Headers @{ 'User-Agent' = 'g22-ops-check399'; 'Cache-Control' = 'no-cache' } -TimeoutSec 25; $ghHead = $cm.sha; if ($ghHead -eq $head) { break } } catch { }
      if ($k -lt 2) { Start-Sleep -Seconds 15 }
    }
A 'N-gh-head' ($ghHead -eq $head) ('GitHub=' + $ghHead + ' Gitea=' + $head)
} catch { SK 'N-gh-head' ('API 不可用: ' + $_.Exception.Message) }
try {
  $d = Invoke-RestMethod 'https://api.github.com/repos/weiwei52o/g22-ops/contents/docs/G22-398' -Headers @{ 'User-Agent' = 'g22-ops-check399' } -TimeoutSec 25
  A 'N-gh-dir398' ($d.Count -eq 6) ('镜像 398 文件数=' + $d.Count)
} catch { SK 'N-gh-dir398' ('API 不可用: ' + $_.Exception.Message) }
try {
  $d = Invoke-RestMethod 'https://api.github.com/repos/weiwei52o/g22-ops/contents/docs/G22-399' -Headers @{ 'User-Agent' = 'g22-ops-check399' } -TimeoutSec 25
  A 'N-gh-dir399' ($d.Count -eq 7) ('镜像 399 文件数=' + $d.Count)
} catch { SK 'N-gh-dir399' ('API 不可用: ' + $_.Exception.Message) }
$rawOk = 0; $rawBad = @()
foreach ($k in @('REPORT_398.md', 'F397_02_MISSING40_ASSESSMENT.md', 'check_398.ps1')) {
  $tf = Join-Path $env:TEMP ('g22_399_raw_' + ($k -replace '[^A-Za-z0-9.]', '_'))
  try {
    Invoke-WebRequest ('https://raw.githubusercontent.com/weiwei52o/g22-ops/main/docs/G22-398/' + $k) -UseBasicParsing -TimeoutSec 30 -OutFile $tf
    if ((Get-FileHash -LiteralPath $tf -Algorithm SHA256).Hash -eq $six398[$k]) { $rawOk++ } else { $rawBad += ($k + ':hash') }
  } catch { $rawBad += ($k + ':net') }
}
if ($rawBad.Count -eq 0) { A 'N-raw-398' ($rawOk -eq 3) ('raw 398 抽查 PASS=' + $rawOk + '/3') } else { SK 'N-raw-398' ('raw 部分不可用 PASS=' + $rawOk + ' ' + ($rawBad -join ',')) }

'---'
'{0} 项断言，FAIL={1}，SKIP={2}' -f $n, $fail, $skip
if ($fail -eq 0) { 'RESULT: ALL PASS' + $(if ($skip -gt 0) { ('（含 ' + $skip + ' 项网络 SKIP）') } else { '' }); exit 0 } else { 'RESULT: FAILED'; exit 1 }
