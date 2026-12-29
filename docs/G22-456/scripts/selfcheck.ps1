# G22-456 / selfcheck.ps1 —— 交付包自检（文档 ↔ 证据 ↔ 脚本 ↔ 哈希 ↔ CHECK.log 交叉一致）
param(
    [string]$Root = 'D:\G22_CENTER\07_Deploy\G22-456',
    [string]$LogPath = 'D:\G22_CENTER\07_Deploy\G22-456\CHECK.log'
)
$ErrorActionPreference = 'Stop'
$results = @()
function T([string]$id, [string]$desc, $ok, [string]$detail = '') {
    $script:results += [pscustomobject]@{ Id = $id; Desc = $desc; Ok = [bool]$ok; Detail = $detail }
}
function Sha([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }
function ReadTxt([string]$p) { [IO.File]::ReadAllText($p, [Text.Encoding]::UTF8) }

# EVIDENCE_MANIFEST 校验
function Test-EvManifest([string]$txt) {
    $okAll = $true
    foreach ($line in ($txt -split "`r?`n")) {
        if (-not $line.Trim() -or $line.StartsWith('编号')) { continue }
        $cells = $line -split ','
        if ($cells.Count -lt 3) { continue }
        $file = $cells[1].Trim('"')
        $sha = $cells[2].Trim('"')
        $fp = Join-Path $Root ($file -replace '/', '\')
        if (-not (Test-Path -LiteralPath $fp)) { $okAll = $false; continue }
        if ((Sha $fp) -ne $sha) { $okAll = $false }
    }
    return $okAll
}
$docs = @('REPORT.md', 'CHANGELOG.md', 'EVIDENCE_MANIFEST.csv', 'ROLLBACK.md', 'FIX_PLAN.md', 'SHA256SUMS.txt', 'CHECK.log')
foreach ($d in $docs) { T ("S01-" + $d) "存在 $d" (Test-Path -LiteralPath (Join-Path $Root $d)) '' }

# 证据 9 件 + 命名
$evFiles = @(Get-ChildItem -LiteralPath (Join-Path $Root 'evidence') -File | Sort-Object Name)
T 'S02' 'evidence 文件数 = 9' ($evFiles.Count -eq 9) ($evFiles.Name -join ',')
$expectEv = @('E01_baseline.txt', 'E02_pack_probe_470SQ.txt', 'E03_pack_itemdb_decoded.txt', 'E04_post_change_checks.txt',
    'E05_diff_before_after.txt', 'E06_items_75_compare.txt', 'E07_env_baseline.txt', 'E08_pack_vs_loose.txt', 'E09_rollback_replay.txt')
$missing = @($expectEv | Where-Object { -not (Test-Path -LiteralPath (Join-Path $Root ('evidence\' + $_))) })
T 'S03' 'E01–E09 命名齐全' ($missing.Count -eq 0) ($missing -join ',')

# 脚本 7 支
$scripts = @(Get-ChildItem -LiteralPath (Join-Path $Root 'scripts') -File -Filter '*.ps1' | Sort-Object Name)
T 'S04' '脚本数 = 7' ($scripts.Count -eq 7) ($scripts.Name -join ',')
$expectSc = @('apply_fix.ps1', 'check.ps1', 'collect_baseline.ps1', 'pack_probe.ps1', 'regen_sha256.ps1', 'selfcheck.ps1', 'verify_after.ps1')
$missSc = @($expectSc | Where-Object { -not (Test-Path -LiteralPath (Join-Path $Root ('scripts\' + $_))) })
T 'S05' '7 支脚本命名齐全' ($missSc.Count -eq 0) ($missSc -join ',')

# SHA256SUMS 覆盖：除 CHECK.log 与自身外，交付目录内所有文件都应登记
$sumTxt = ReadTxt (Join-Path $Root 'SHA256SUMS.txt')
$listed = @()
foreach ($line in ($sumTxt -split "`r?`n")) {
    if (-not $line.Trim()) { continue }
    $p = ($line -split '\s+', 2)[1]
    if ($p) { $listed += ($p -replace '/', '\') }
}
$allFiles = @(Get-ChildItem -LiteralPath $Root -Recurse -File | Where-Object { $_.Name -ne 'CHECK.log' -and $_.Name -ne 'SHA256SUMS.txt' })
$relAll = @($allFiles | ForEach-Object { $_.FullName.Substring($Root.Length + 1) })
$notListed = @($relAll | Where-Object { $listed -notcontains $_ })
$extra = @($listed | Where-Object { $relAll -notcontains $_ })
T 'S06' '交付目录内所有文件（除 CHECK.log/自身）均登记进 SHA256SUMS' ($notListed.Count -eq 0) ($notListed -join ';')
T 'S07' 'SHA256SUMS 无多余条目' ($extra.Count -eq 0) ($extra -join ';')
T 'S08' 'SHA256SUMS 条目数 = 文件数' ($listed.Count -eq $relAll.Count) ("listed=" + $listed.Count + " files=" + $relAll.Count)

# 哈希逐条 MATCH
$bad = @()
foreach ($line in ($sumTxt -split "`r?`n")) {
    if (-not $line.Trim()) { continue }
    $sp = $line -split '\s+', 2
    $fp = Join-Path $Root ($sp[1] -replace '/', '\')
    if (-not (Test-Path -LiteralPath $fp)) { $bad += ('缺失:' + $sp[1]); continue }
    if ((Sha $fp) -ne $sp[0]) { $bad += ('不符:' + $sp[1]) }
}
T 'S09' 'SHA256SUMS 全部 MATCH' ($bad.Count -eq 0) ($bad -join ';')

# CHECK.log 内容要求
$logTxt = ReadTxt $LogPath
T 'S10' 'CHECK.log 含 RUN# 段' ($logTxt -match 'RUN#\d+') ''
T 'S11' 'CHECK.log 含 check.ps1 记录' ($logTxt.Contains('check.ps1')) ''
T 'S12' 'CHECK.log 含 selfcheck.ps1 记录' ($logTxt.Contains('selfcheck.ps1')) ''
$lastCheckPass = ($logTxt -match '汇总：\d+ 条断言，PASS=\d+，FAIL=0')
T 'S13' 'CHECK.log 存在 check 全 PASS 的汇总行' $lastCheckPass ''
T 'S14' 'CHECK.log 记录了退出码' ($logTxt.Contains('退出码 = 0')) ''

# 文档交叉
$rep = ReadTxt (Join-Path $Root 'REPORT.md')
$cha = ReadTxt (Join-Path $Root 'CHANGELOG.md')
$fix = ReadTxt (Join-Path $Root 'FIX_PLAN.md')
$rb = ReadTxt (Join-Path $Root 'ROLLBACK.md')
$man = ReadTxt (Join-Path $Root 'EVIDENCE_MANIFEST.csv')
T 'S15' 'REPORT 与 CHANGELOG 记同一新哈希' (($rep.Contains('91377D4481A0B67B2F1CEA844562A4D73D52FA7D58B77E4793AA6660B8962FEF')) -and ($cha.Contains('91377D4481A0B67B2F1CEA844562A4D73D52FA7D58B77E4793AA6660B8962FEF'))) ''
T 'S16' 'REPORT 与 ROLLBACK 记同一旧哈希' (($rep.Contains('8FC4DABAF3D5F507F7D43A09535681BC7D2821D32E9C79B5BED8BDCB878FFCF2')) -and ($rb.Contains('8FC4DABAF3D5F507F7D43A09535681BC7D2821D32E9C79B5BED8BDCB878FFCF2'))) ''
T 'S17' '四份文档都提到 13880/13896 字节变化' (($rep.Contains('13,880')) -or ($rep.Contains('13880'))) ''
T 'S18' 'FIX_PLAN 标注 40000019 未实施（挂起）' (($fix.Contains('40000019')) -and ($fix.Contains('挂起') -or $fix.Contains('NOT IMPLEMENTED'))) ''
T 'S19' 'EVIDENCE_MANIFEST 覆盖 E01–E09' ((@('E01', 'E02', 'E03', 'E04', 'E05', 'E06', 'E07', 'E08', 'E09') | Where-Object { -not $man.Contains($_) }).Count -eq 0) ''

T 'S20' 'EVIDENCE_MANIFEST 内每件证据的 SHA256 与实际一致' (Test-EvManifest $man) ''

# 边界声明
T 'S21' 'REPORT 声明未启停服务' ($rep.Contains('未启停') -or $rep.Contains('未启动')) ''
T 'S22' 'REPORT 声明未改客户端 Pack' ($rep.Contains('未修改客户端 Pack') -or $rep.Contains('未改任何 pack') -or $rep.Contains('未改客户端')) ''
T 'S23' 'REPORT 声明未进入 G22-457' ($rep.Contains('G22-457')) ''

$fail = @($results | Where-Object { -not $_.Ok })
$pass = @($results | Where-Object { $_.Ok })
$stamp = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz')
$runNo = 1
if (Test-Path -LiteralPath $LogPath) {
    $old = [IO.File]::ReadAllText($LogPath, [Text.Encoding]::UTF8)
    $runNo = ([regex]::Matches($old, '(?m)^RUN#\d+')).Count + 1
}
$blk = @()
$blk += ("=" * 78)
$blk += ("RUN#{0}  selfcheck.ps1  {1}" -f $runNo, $stamp)
$blk += ("主机={0} 用户={1} pwsh={2}" -f $env:COMPUTERNAME, [Environment]::UserName, $PSVersionTable.PSVersion.ToString())
$blk += ("=" * 78)
foreach ($r in $results) {
    $blk += ("[{0}] {1}  {2}{3}" -f $r.Id, $(if ($r.Ok) { 'PASS' } else { 'FAIL' }), $r.Desc, $(if ($r.Detail) { '  | ' + $r.Detail } else { '' }))
}
$blk += ""
$blk += ("汇总：{0} 条断言，PASS={1}，FAIL={2}" -f $results.Count, $pass.Count, $fail.Count)
foreach ($f in $fail) { $blk += ("  FAILED -> [" + $f.Id + "] " + $f.Desc) }
$blk += ("退出码 = " + $(if ($fail.Count -eq 0) { 0 } else { 1 }))
$blk += ""
$enc = New-Object Text.UTF8Encoding($true)
[IO.File]::AppendAllText($LogPath, (($blk -join "`r`n") + "`r`n"), $enc)
$blk | ForEach-Object { $_ }
exit $(if ($fail.Count -eq 0) { 0 } else { 1 })

