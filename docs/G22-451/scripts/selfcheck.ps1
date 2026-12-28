# G22-451 selfcheck.ps1 —— 独立反查（不复用 check.ps1 断言，从原始证据重算）
$ErrorActionPreference = 'Continue'
$Root     = 'D:\G22_CENTER\07_Deploy\G22-451'
$ProdRoot = 'D:\G22_CENTER\01_Server\Production'
$Repo     = 'D:\G22_CENTER\04_Repository\g22-ops'
$Docs     = Join-Path $Repo 'docs\G22-451'
$Git      = 'C:\Program Files\Git\cmd\git.exe'
$Log      = Join-Path $Root 'CHECK.log'
$script:pass = 0; $script:fail = 0
$script:lines = New-Object System.Collections.Generic.List[string]

function Assert([string]$Name, [bool]$Ok, [string]$Detail) {
    if ($Ok) { $script:pass++; $script:lines.Add(('PASS  {0,-50} {1}' -f $Name, $Detail)) }
    else     { $script:fail++; $script:lines.Add(('FAIL  {0,-50} {1}' -f $Name, $Detail)) }
}

$script:lines.Add('==============================================================')
$script:lines.Add('G22-451 SELFCHECK  ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$script:lines.Add('==============================================================')

# 1 SHA256SUMS 全量复核（排除自身）
$sums = Join-Path $Root 'SHA256SUMS.txt'
if (Test-Path -LiteralPath $sums) {
    $bad = @(); $n = 0
    foreach ($line in Get-Content -LiteralPath $sums -Encoding UTF8) {
        if ($line -match '^([0-9A-Fa-f]{64})\s+\*?(.+)$') {
            $h = $Matches[1].ToUpper(); $rel = $Matches[2].Trim()
            $p = Join-Path $Root $rel
            if (-not (Test-Path -LiteralPath $p)) { $bad += ($rel + '(MISSING)'); continue }
            $n++
            if ((Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash -ne $h) { $bad += $rel }
        }
    }
    Assert 'SHA256SUMS 逐项 MATCH' (($bad.Count -eq 0) -and ($n -ge 12)) ('checked=' + $n + ' bad=' + ($bad -join ','))
} else { Assert 'SHA256SUMS 存在' $false 'missing' }

# 2 从原始证据反算 Everyone 计数，与 E08 一致
$d4 = Import-Csv -LiteralPath (Join-Path $Root 'evidence\E04_explicit_ace_dirs.csv')
$f4 = Import-Csv -LiteralPath (Join-Path $Root 'evidence\E04_explicit_ace_files.csv')
$evD = @($d4 | Where-Object { $_.Explicit -match 'Everyone=FullControl' }).Count
$evF = @($f4 | Where-Object { $_.Explicit -match 'Everyone=FullControl' }).Count
$ap  = @($d4 | Where-Object { $_.Explicit -match 'APPPOOL' }).Count
Assert 'E04 目录 Everyone=868' ($evD -eq 868) ('=' + $evD)
Assert 'E04 文件 Everyone=25450' ($evF -eq 25450) ('=' + $evF)
Assert 'E04 应用池显式目录=32' ($ap -eq 32) ('=' + $ap)
$inv = Import-Csv -LiteralPath (Join-Path $Root 'ACL_INVENTORY.csv')
$aggD = ($inv | Where-Object { $_.RelPath -eq '[AGG] Everyone=FullControl 显式授权（目录）' }).ExplicitACE
$aggF = ($inv | Where-Object { $_.RelPath -eq '[AGG] Everyone=FullControl 显式授权（文件）' }).ExplicitACE
Assert 'ACL_INVENTORY 聚合行与 E04 同数' (($aggD -match '868') -and ($aggF -match '25450')) ($aggD + ' / ' + $aggF)

# 3 抽样重取 ACL，与清单描述一致（独立 Get-Acl）
$tgt = '.\GameServer64_ch1\data\db', '.\_logs', '.\wwwroot', '.\LoginServer64\BLOG'
foreach ($t in $tgt) {
    $full = Join-Path $ProdRoot ($t -replace '^\.\\','')
    $row = $inv | Where-Object { $_.RelPath -eq $t }
    if ($row -and (Test-Path -LiteralPath $full)) {
        $a = Get-Acl -LiteralPath $full
        $auNow = (@($a.Access | Where-Object { $_.IdentityReference -like '*Authenticated Users*' }).Count -gt 0)
        $auRow = ($row.AuthenticatedUsers -match 'I:')
        Assert ('抽样 ACL 一致: ' + $t) ($auNow -eq $auRow) ('live AU=' + $auNow + ' row AU=' + $auRow)
    } else { Assert ('抽样样本可用: ' + $t) $false 'missing row or path' }
}

# 4 保护哈希（独立第二次比对）
$pair = @(
    @('D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md','8E1433EA23B65209AC722341B36ADADDCBFF166969BBAFF987743841CAB547A0'),
    @('D:\g20s2\docs\G20魔改知识档案.md','00179421130585552EBAC4FB97903D865B6256F95F58083EC0499716BAB789EF'),
    @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1','38AA6F43C65744B2962E3F8A5854DFEB8FBA20298F20AAF456AF2E7FAC57B39D'),
    @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1','2C1990F8F3CE3753B80E0DD64E963376E06537162DE43D933F42DF8031C98D86'),
    @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1','F0683B94596997B2E35711536CF89D7B8CF7A68718EAF63F9CC0B669F2D74717')
)
foreach ($x in $pair) {
    $ok = (Test-Path -LiteralPath $x[0]) -and ((Get-FileHash -LiteralPath $x[0] -Algorithm SHA256).Hash -eq $x[1])
    Assert ('保护哈希二次 MATCH: ' + (Split-Path $x[0] -Leaf)) $ok ''
}

# 5 仓库侧与本地逐文件一致（docs/G22-451）
if (Test-Path -LiteralPath $Docs) {
    $local = @(Get-ChildItem -LiteralPath $Root -Recurse -File -ErrorAction SilentlyContinue)
    $mismatch = @(); $cnt = 0
    foreach ($f in $local) {
        $rel = $f.FullName.Substring($Root.Length).TrimStart('\')
        if ($f.Name -eq 'CHECK.log') { continue }
        $rp = Join-Path $Docs $rel
        if (Test-Path -LiteralPath $rp) {
            $cnt++
            if ((Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash -ne (Get-FileHash -LiteralPath $rp -Algorithm SHA256).Hash) { $mismatch += $rel }
        }
    }
    Assert '入仓 docs/G22-451 与本地一致' ($mismatch.Count -eq 0) ('compared=' + $cnt + ' mismatch=' + ($mismatch -join ','))
} else { Assert '入仓 docs/G22-451 存在' $false $Docs }

# 6 Git 三端一致
if (Test-Path -LiteralPath $Git) {
    $head   = (& $Git -C $Repo rev-parse HEAD).Trim()
    $origin = (& $Git -C $Repo rev-parse 'origin/main').Trim()
    $gh     = (& $Git -C $Repo rev-parse 'github/main' 2>$null).Trim()
    Assert 'HEAD = origin/main' ($head -eq $origin) ($head.Substring(0,7) + ' vs ' + $origin.Substring(0,7))
    Assert 'HEAD = github/main' ($head -eq $gh) $(if ($gh) { $head.Substring(0,7) + ' vs ' + $gh.Substring(0,7) } else { 'github/main 未取到' })
    $dirty = @(& $Git -C $Repo status --porcelain | Where-Object { $_ -match 'G22-451' })
    Assert '工作区无 G22-451 未提交改动' ($dirty.Count -eq 0) ('dirty=' + ($dirty -join ';'))
} else { Assert 'git 可用' $false $Git }

$script:lines.Add('--------------------------------------------------------------')
$script:lines.Add(('SELFCHECK RESULT  PASS={0}  FAIL={1}  exit={2}' -f $script:pass, $script:fail, $(if ($script:fail -gt 0) { 1 } else { 0 })))
[IO.File]::AppendAllLines($Log, [string[]]$script:lines, (New-Object System.Text.UTF8Encoding($false)))
$script:lines | ForEach-Object { Write-Host $_ }
if ($script:fail -gt 0) { exit 1 } else { exit 0 }
