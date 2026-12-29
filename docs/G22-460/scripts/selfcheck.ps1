# G22-460 交付自检：10 项（交叉一致性 / 空白占位 / 镜像与历史 tag）
param([string]$Root = 'D:\G22_CENTER\07_Deploy\G22-460')
$ErrorActionPreference = 'Stop'

$script:pass = 0
$script:fail = 0
$script:fails = @()

function Get-HashOf([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }
function Get-LenOf([string]$p) { (Get-Item -LiteralPath $p).Length }
function Raw([string]$p) { Get-Content -LiteralPath $p -Raw -Encoding UTF8 }
function Has([string]$p, [string]$pat) { if (-not (Test-Path -LiteralPath $p)) { return $false }; return ((Raw $p) -match [regex]::Escape($pat)) }
function T([string]$id, [string]$desc, [scriptblock]$test) {
    $ok = $false; $err = ''
    try { $ok = [bool](& $test) } catch { $ok = $false; $err = $_.Exception.Message }
    if ($ok) { $script:pass++; Write-Output ("  [PASS] {0}  {1}" -f $id, $desc) }
    else { $script:fail++; $script:fails += "$id $desc"; Write-Output ("  [FAIL] {0}  {1}" -f $id, $desc); if ($err) { Write-Output ("         ERR: " + $err) } }
}

$git = 'C:\Program Files\Git\cmd\git.exe'
$repo = 'D:\G22_CENTER\04_Repository\g22-ops'

Write-Output '=== G22-460 SELFCHECK ==='
Write-Output ("Root = " + $Root)
Write-Output ''

T 'X-01' '交付目录文件数符合预期（>=20 且无多余类型）' {
    $all = Get-ChildItem -LiteralPath $Root -Recurse -File
    $allowed = @('.md', '.csv', '.txt', '.log', '.ps1')
    $bad = @($all | Where-Object { $allowed -notcontains $_.Extension })
    ($all.Count -ge 20) -and ($bad.Count -eq 0)
}
T 'X-02' 'manifest 分类计数 E=10 / S=5 / D=4' {
    $rows = Import-Csv -LiteralPath "$Root\EVIDENCE_MANIFEST.csv"
    $e = @($rows | Where-Object { $_.id -like 'E*' }).Count
    $s = @($rows | Where-Object { $_.id -like 'S*' }).Count
    $d = @($rows | Where-Object { $_.id -like 'D*' }).Count
    ($e -eq 10) -and ($s -eq 5) -and ($d -eq 4)
}
T 'X-03' 'manifest 所有 path 为绝对路径且存在' {
    $ok = $true
    foreach ($r in (Import-Csv -LiteralPath "$Root\EVIDENCE_MANIFEST.csv")) {
        if (-not [System.IO.Path]::IsPathRooted($r.path)) { $ok = $false; break }
        if (-not (Test-Path -LiteralPath $r.path)) { $ok = $false; break }
    }
    $ok
}
T 'X-04' '文档无占位符（TODO / 待填 / XXX）' {
    $bad = @()
    foreach ($f in @('REPORT.md', 'ITEM_COMPARISON.md', 'BLOCKER_MATRIX.md', 'ROLLBACK.md')) {
        $t = Raw "$Root\$f"
        if ($t -match 'TODO|待填|XXX|FIXME') { $bad += $f }
    }
    $bad.Count -eq 0
}
T 'X-05' '10 件证据均 >= 800 B（无空壳证据）' {
    $ok = $true
    foreach ($e in (Get-ChildItem -LiteralPath "$Root\evidence" -File)) { if ($e.Length -lt 800) { $ok = $false; break } }
    $ok
}
T 'X-06' '文档与证据数字一致（75 / 62 / 0 引用 / L223）' {
    $rep = Raw "$Root\REPORT.md"; $e4 = Raw "$Root\evidence\E04_shop_entries.txt"; $e9 = Raw "$Root\evidence\E09_duplicate_matrix.txt"
    $a = (($rep -match '75 条') -and ($rep -match '62 条') -and ($rep -match 'L223'))
    $b = (($e4 -match '75') -and ($e4 -match '62'))
    $c = ($e9 -match '0 命中')
    $a -and $b -and $c
}
T 'X-07' '无临时/垃圾文件（*.tmp / *.bak / ~* / _work*）' {
    @(Get-ChildItem -LiteralPath $Root -Recurse -File | Where-Object { $_.Name -match '\.(tmp|bak)$|^~|^_work' }).Count -eq 0
}
T 'X-08' '仓库镜像 docs\G22-460 若存在则逐文件哈希一致' {
    $m = "$repo\docs\G22-460"
    if (-not (Test-Path -LiteralPath $m)) { Write-Output '         NOTE: 镜像未建立，本项按跳过处理（首次门禁阶段）'; return $true }
    $ok = $true
    foreach ($f in (Get-ChildItem -LiteralPath "$Root" -Recurse -File | Where-Object { $_.FullName -notmatch '\\logs\\' })) {
        $rel = $f.FullName.Substring($Root.Length + 1)
        $dst = Join-Path $m $rel
        if (-not (Test-Path -LiteralPath $dst)) { Write-Output ("         MISSING IN MIRROR: " + $rel); $ok = $false; break }
        if ((Get-HashOf $dst) -ne (Get-HashOf $f.FullName)) { Write-Output ("         HASH DIFF: " + $rel); $ok = $false; break }
    }
    $ok
}
T 'X-09' '历史 tag g22-459-final 未被移动（= d2781ae…）' {
    $sha = (& $git -C $repo rev-parse 'g22-459-final^{commit}').Trim()
    $sha -eq 'd2781ae38f65e6fb5822f027cc06e66426802937'
}
T 'X-10' 'REPORT 写明停止点（不进入 G22-461）' {
    (Has "$Root\REPORT.md" '不进入 G22-461')
}

Write-Output ''
Write-Output ("SUMMARY PASS={0} FAIL={1} TOTAL={2}" -f $script:pass, $script:fail, ($script:pass + $script:fail))
if ($script:fail -gt 0) {
    Write-Output 'FAILED ITEMS:'
    $script:fails | ForEach-Object { Write-Output ('  - ' + $_) }
    Write-Output 'SELFCHECK RESULT: FAIL'
    exit 1
} else {
    Write-Output 'SELFCHECK RESULT: PASS'
    exit 0
}
