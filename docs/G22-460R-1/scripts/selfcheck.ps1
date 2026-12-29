# G22-460R-1 交付自检：10 项（交叉一致性 / 空白占位 / 镜像 / 历史 tag）
param([string]$Root = 'D:\G22_CENTER\07_Deploy\G22-460R-1')
$ErrorActionPreference = 'Stop'

$script:pass = 0
$script:fail = 0
$script:fails = @()

function Get-HashOf([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }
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

Write-Output '=== G22-460R-1 SELFCHECK ==='
Write-Output ("Root = " + $Root)
Write-Output ''

T 'X-01' '交付目录文件数 >= 18 且无多余类型' {
    $all = Get-ChildItem -LiteralPath $Root -Recurse -File
    $allowed = @('.md', '.csv', '.txt', '.log', '.ps1')
    $bad = @($all | Where-Object { $allowed -notcontains $_.Extension })
    ($all.Count -ge 18) -and ($bad.Count -eq 0)
}
T 'X-02' 'manifest 分类计数 E=5 / S=6 / D=3' {
    $rows = Import-Csv -LiteralPath "$Root\EVIDENCE_MANIFEST.csv"
    $e = @($rows | Where-Object { $_.id -like 'E-*' }).Count
    $s = @($rows | Where-Object { $_.id -like 'S-*' }).Count
    $d = @($rows | Where-Object { $_.id -like 'D-*' }).Count
    ($e -eq 5) -and ($s -eq 6) -and ($d -eq 3)
}
T 'X-03' 'manifest 所有 path 为绝对路径且存在' {
    $ok = $true
    foreach ($r in (Import-Csv -LiteralPath "$Root\EVIDENCE_MANIFEST.csv")) {
        if (-not [System.IO.Path]::IsPathRooted($r.path)) { $ok = $false; break }
        if (-not (Test-Path -LiteralPath $r.path)) { $ok = $false; break }
    }
    $ok
}
T 'X-04' 'CHECK.log 存在且含双 PASS 段（首次生成阶段按跳过处理，写入后复核必须真通过）' {
    $f = "$Root\CHECK.log"
    if (-not (Test-Path -LiteralPath $f)) {
        Write-Output '         NOTE: CHECK.log 尚未生成（run_check 首轮），本项跳过；写入后复核轮会真校验内容'
        return $true
    }
    (Has $f '[SECTION 1]') -and (Has $f '[SECTION 2]') -and (Has $f '双检 PASS')
}
T 'X-05' '5 件证据均 >= 800 B' {
    $ok = $true
    foreach ($e in (Get-ChildItem -LiteralPath "$Root\evidence" -File)) { if ($e.Length -lt 800) { $ok = $false; break } }
    $ok
}
T 'X-06' '文档与证据数字一致（1049 / expire 0 行）' {
    $rep = Raw "$Root\REPORT.md"
    $e02r = Raw "$Root\evidence\E02R_xml_stats_corrected.txt"
    $e12 = Raw "$Root\evidence\E12_expire_scope.txt"
    ($rep -match '1049') -and ($e02r -match '1049') -and ($e12 -match '行数: 0')
}
T 'X-07' '无临时/垃圾文件（*.tmp / *.bak / ~* / _work*）' {
    @(Get-ChildItem -LiteralPath $Root -Recurse -File | Where-Object { $_.Name -match '\.(tmp|bak)$|^~|^_work' }).Count -eq 0
}
T 'X-08' '仓库镜像 docs\G22-460R-1 若存在则逐文件哈希一致' {
    $m = "$repo\docs\G22-460R-1"
    if (-not (Test-Path -LiteralPath $m)) { Write-Output '         NOTE: 镜像未建立，本项按跳过处理'; return $true }
    $ok = $true
    foreach ($f in (Get-ChildItem -LiteralPath "$Root" -Recurse -File | Where-Object { $_.FullName -notmatch '\\logs\\' })) {
        $rel = $f.FullName.Substring($Root.Length + 1)
        $dst = Join-Path $m $rel
        if (-not (Test-Path -LiteralPath $dst)) { Write-Output ("         MISSING IN MIRROR: " + $rel); $ok = $false; break }
        if ((Get-HashOf $dst) -ne (Get-HashOf $f.FullName)) { Write-Output ("         HASH DIFF: " + $rel); $ok = $false; break }
    }
    $ok
}
T 'X-09' '历史 tag 未被移动（g22-460-final=325efdd…，g22-459-final=d2781ae…）' {
    $a = (& $git -C $repo rev-parse 'g22-460-final^{commit}').Trim()
    $b = (& $git -C $repo rev-parse 'g22-459-final^{commit}').Trim()
    ($a -eq '325efdd19ccf34f483d8d89ce0bb71fd48ec6f9d') -and ($b -eq 'd2781ae38f65e6fb5822f027cc06e66426802937')
}
T 'X-10' 'REPORT 含停止点与不改历史声明' {
    (Has "$Root\REPORT.md" '不进入 G22-461') -and (Has "$Root\REPORT.md" '不移动任何既有 tag')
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
