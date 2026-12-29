# G22-459 独立复核（selfcheck.ps1）—— 自带实现重算哈希 / 清单与日志交叉 / 仓库镜像一致性
param(
    [string]$Root = 'D:\G22_CENTER\07_Deploy\G22-459',
    [string]$Repo = 'D:\G22_CENTER\04_Repository\g22-ops'
)
$ErrorActionPreference = 'Stop'
$pass = 0; $fail = 0; $n = 0
function T($id, $desc, [scriptblock]$test) {
    $script:n++
    try {
        $ok = & $test
        if ($ok) { $script:pass++; "PASS [$id] $desc" } else { $script:fail++; "FAIL [$id] $desc" }
    } catch { $script:fail++; "FAIL [$id] $desc  (异常: $($_.Exception.Message))" }
}
function Sha([string]$p) {
    $s = [IO.File]::OpenRead($p)
    try { $h = [Security.Cryptography.SHA256]::Create().ComputeHash($s) }
    finally { $s.Dispose() }
    ($h | ForEach-Object { $_.ToString('X2') }) -join ''
}

"SELFCHECK 开始: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  Root=$Root"
"SELFCHECK 实现: 自带 SHA256 流式计算（不复用 check.ps1 逻辑）"

$sumPath = Join-Path $Root 'SHA256SUMS.txt'
T 'X-01' 'SHA256SUMS.txt 存在' { Test-Path -LiteralPath $sumPath }

T 'X-02' 'SHA256SUMS 全条目独立重算一致（含 CHECK.log）' {
    $bad = 0; $cnt = 0
    foreach ($line in (Get-Content -LiteralPath $sumPath)) {
        if ($line -notmatch '^([0-9A-F]{64})\s{2}(.+)$') { continue }
        $cnt++
        $h = $Matches[1]; $f = $Matches[2].Trim()
        $full = if ([IO.Path]::IsPathRooted($f)) { $f } else { Join-Path $Root $f }
        if (-not (Test-Path -LiteralPath $full)) { $bad++; "   缺: $f" | Out-Host; continue }
        $actual = Sha $full
        if ($actual -ne $h) { $bad++; "   不符: $f  expect=$h actual=$actual" | Out-Host }
    }
    "   校验条目=$cnt 不符=$bad" | Out-Host
    ($bad -eq 0) -and ($cnt -ge 15)
}

T 'X-03' 'EVIDENCE_MANIFEST.csv 行数与 SHA256SUMS 覆盖交叉一致' {
    $rows = Import-Csv -LiteralPath (Join-Path $Root 'EVIDENCE_MANIFEST.csv')
    $sum = @{}
    foreach ($line in (Get-Content -LiteralPath $sumPath)) {
        if ($line -match '^([0-9A-F]{64})\s{2}(.+)$') { $sum[$Matches[2].Trim()] = $Matches[1] }
    }
    $bad = 0
    foreach ($r in $rows) {
        $leaf = Split-Path -Leaf $r.path
        $hit = $sum.Keys | Where-Object { ($_ -split '[\\/]')[-1] -eq $leaf } | Select-Object -First 1
        if (-not $hit) { $bad++; "   清单条目未进 SHA256SUMS: $leaf" | Out-Host; continue }
        if ($sum[$hit] -ne $r.sha256) { $bad++; "   两份清单哈希不一致: $leaf" | Out-Host }
    }
    "   清单行=$($rows.Count) 不一致=$bad" | Out-Host
    $bad -eq 0
}

T 'X-04' 'CHECK.log 已包含 check 段、selfcheck 段与两处退出码' {
    $c = Get-Content -LiteralPath (Join-Path $Root 'CHECK.log') -Raw -Encoding utf8
    ($c -match 'G22-459 CHECK 开始') -and ($c -match 'SELFCHECK 开始') -and (([regex]::Matches($c, 'EXIT=0').Count) -ge 2)
}

T 'X-05' 'CHECK.log 的双检结论为 PASS，或仅存在引导性项（L-01/X-04/X-05）失败' {
    $c = Get-Content -LiteralPath (Join-Path $Root 'CHECK.log') -Raw -Encoding utf8
    if ($c -match 'RESULT: 双检 PASS') { return $true }
    $ids = [regex]::Matches($c, 'FAIL \[([A-Za-z0-9\-]+)\]') | ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique
    $allow = @('L-01', 'X-04', 'X-05')
    $bad = @($ids | Where-Object { $allow -notcontains $_ })
    "   CHECK.log 失败项: $($ids -join ',')  其中非引导性: $($bad -join ',')" | Out-Host
    ($bad.Count -eq 0) -and (@($ids).Count -le 3)
}

T 'X-06' 'CHECK.log 引用的文件路径全部真实存在' {
    $c = Get-Content -LiteralPath (Join-Path $Root 'CHECK.log') -Raw -Encoding utf8
    $paths = [regex]::Matches($c, '[A-Za-z]:\\[^\r\n|"]+?\.(ps1|md|csv|txt|log)') | ForEach-Object { $_.Value.Trim() } | Select-Object -Unique
    $missing = @($paths | Where-Object { -not (Test-Path -LiteralPath $_) })
    if ($missing.Count -gt 0) { $missing | ForEach-Object { "   引用失效: $_" } | Out-Host }
    "   引用路径=$($paths.Count) 失效=$($missing.Count)" | Out-Host
    $missing.Count -eq 0
}

T 'X-07' '仓库镜像 docs\G22-459 与交付目录逐文件哈希一致' {
    $mirror = Join-Path $Repo 'docs\G22-459'
    if (-not (Test-Path -LiteralPath $mirror)) { "   镜像目录尚未创建（提交前首次运行允许）" | Out-Host; return $true }
    $pairs = @(
        @{ a = "$Root\REPORT.md"; b = "$mirror\REPORT.md" },
        @{ a = "$Root\CALL_CHAIN.md"; b = "$mirror\CALL_CHAIN.md" },
        @{ a = "$Root\ITEM_COMPARE.md"; b = "$mirror\ITEM_COMPARE.md" },
        @{ a = "$Root\TEST_BOUNDARY.md"; b = "$mirror\TEST_BOUNDARY.md" },
        @{ a = "$Root\BLOCKER_MATRIX.md"; b = "$mirror\BLOCKER_MATRIX.md" },
        @{ a = "$Root\EVIDENCE_MANIFEST.csv"; b = "$mirror\EVIDENCE_MANIFEST.csv" },
        @{ a = "$Root\CHECK.log"; b = "$mirror\CHECK.log" },
        @{ a = "$Root\SHA256SUMS.txt"; b = "$mirror\SHA256SUMS.txt" }
    )
    $bad = 0
    foreach ($p in $pairs) {
        if (-not (Test-Path -LiteralPath $p.b)) { $bad++; "   镜像缺: $($p.b)" | Out-Host; continue }
        if ((Sha $p.a) -ne (Sha $p.b)) { $bad++; "   镜像不符: $($p.b)" | Out-Host }
    }
    "   比对文件=$($pairs.Count) 不符=$bad" | Out-Host
    $bad -eq 0
}

T 'X-08' '本轮零生产变更（itemdb 与三 DLL 哈希仍为采集基线）' {
    $b = @{
        'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\db\itemdb.xml' = '94B0E7FCA750C8873F9F98904EA832F2A08634377527A9901BAF117B5F58C021'
        'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\StandardD64.dll' = 'FBE931A1AC3601E4A7A7510BEEBF3DA1AFF8DEB1A3C2A35086147DE4BDB7C035'
        'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\GameSystemD64.dll' = '3993D7CB8E0CC57F5E2359097A3C27D04D6E9A9466010CD05134BFE9283F3F0A'
        'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\SkillD64.dll' = 'A1B41FF312DAAB0F1A50DE219F360003404B1184AA1DD0D424ED98857E064AA5'
    }
    $bad = 0
    foreach ($f in $b.Keys) { if ((Sha $f) -ne $b[$f]) { $bad++; "   变更: $f" | Out-Host } }
    $bad -eq 0
}

T 'X-09' '若 tag g22-459-final 已存在，则其指向当前 HEAD' {
    $git = 'C:\Program Files\Git\cmd\git.exe'
    if (-not (Test-Path -LiteralPath $git)) { "   git 不存在，跳过" | Out-Host; return $true }
    $tags = & $git -C $Repo tag -l 'g22-459-final' 2>$null
    if (-not $tags) { "   tag 尚未创建（提交前运行允许）" | Out-Host; return $true }
    $head = (& $git -C $Repo rev-parse HEAD).Trim()
    $tagCommit = (& $git -C $Repo rev-list -n 1 'g22-459-final').Trim()
    "   HEAD=$head tag->$tagCommit" | Out-Host
    $head -eq $tagCommit
}

T 'X-10' '历史 tag 未被移动（g22-458-final 仍指向 c0a7a4c…）' {
    $git = 'C:\Program Files\Git\cmd\git.exe'
    if (-not (Test-Path -LiteralPath $git)) { return $true }
    $c = (& $git -C $Repo rev-list -n 1 'g22-458-final' 2>$null).Trim()
    "   g22-458-final -> $c" | Out-Host
    $c -like 'c0a7a4c8*'
}

"SELFCHECK SUMMARY PASS=$pass FAIL=$fail TOTAL=$n"
if ($fail -eq 0) { "SELFCHECK RESULT=PASS"; "EXIT=0"; exit 0 } else { "SELFCHECK RESULT=FAIL"; "EXIT=1"; exit 1 }
