# G22-367 审计脚本（只读）：三通道盘点 + 签名自洽 + 清单↔实体 + G22-364 包复算 + 脚本静态断言
# 硬性边界：只读取；不写生产、dev、pub；不 apply / rollback；不启停服务；不连库。
# 输出：控制台 + 同目录 AUDIT.txt；退出码 0=PASS / 1=有 FAIL（UNKNOWN 计入 FAIL，不允许"未知编码给可信行数"）
[CmdletBinding()]
param(
    [string]$Master = 'D:\G22_CENTER\01_Server\Production\_master',
    [string]$Deploy364 = 'D:\G22_CENTER\07_Deploy\G22-364',
    [string]$PubKey = 'D:\G22_CENTER\04_Repository\g22-ops\tools\launcher_signing\launcher_pubkey.b64',
    [string]$OutFile = (Join-Path $PSScriptRoot 'AUDIT.txt')
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'TextShape367.ps1')

$sb = New-Object System.Text.StringBuilder
function W([string]$s) { [void]$sb.AppendLine($s); Write-Host $s }
function Get-Sha([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToUpperInvariant() }
function Get-SigOk([string]$manifest, [string]$sigFile, [string]$version) {
    $sha = (([BitConverter]::ToString(([Security.Cryptography.SHA256]::Create()).ComputeHash([IO.File]::ReadAllBytes($manifest))) -replace '-', '')).ToLowerInvariant()
    $canon = "G20S2-MANIFEST`n$($version.Trim())`n$sha"
    $sig = [Convert]::FromBase64String(([IO.File]::ReadAllText($sigFile)).Trim())
    $rsa = New-Object Security.Cryptography.RSACryptoServiceProvider
    $pubXml = Get-Content -LiteralPath $PubKey -Raw
    if ($pubXml -notmatch '<RSAKeyValue>') { $pubXml = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($pubXml.Trim())) }
    $rsa.FromXmlString($pubXml)
    return [pscustomobject]@{ Ok = $rsa.VerifyData([Text.Encoding]::UTF8.GetBytes($canon), 'SHA256', $sig); CanonSha = $sha; SigBytes = $sig.Length }
}

$fail = 0
function Check($cond, [string]$msg) { if ($cond) { W ("  [PASS] " + $msg) } else { W ("  [FAIL] " + $msg); $script:fail++ } }

W "================================================================"
W " G22-367 审计（只读）  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
W " 脚本：audit367.ps1 + TextShape367.ps1（编码口径见 G22-367 REPORT §A）"
W "================================================================"

# ---------------- 1 三通道核心文件 ----------------
W ""
W "---- 1 三通道核心文件（bytes / sha256 / mtime / 编码 / 版本 / 行数）----"
$channels = 'Launcher', 'Launcher_dev', 'Launcher_pub'
$names = 'files.txt', 'files.txt.sig', 'version.txt', 'cleanup.txt', 'cleanup.txt.sig', 'removed.txt', 'files.boot.txt', 'files.boot.txt.sig'
$inv = @{}
foreach ($ch in $channels) {
    $dir = Join-Path $Master $ch
    W "[$ch]  $dir"
    foreach ($n in $names) {
        $p = Join-Path $dir $n
        if (-not (Test-Path -LiteralPath $p)) { W ("  {0,-20} MISSING" -f $n); continue }
        $fi = Get-Item -LiteralPath $p
        $shape = Get-TextShape367 -Path $p
        $inv["$ch/$n"] = [pscustomobject]@{ Path = $p; Bytes = $fi.Length; Sha = (Get-Sha $p); Mtime = $fi.LastWriteTime; Shape = $shape }
        $linesTxt = if ($null -eq $shape.Lines) { 'n/a(UNTRUSTED)' } else { [string]$shape.Lines }
        W ("  {0,-20} {1,9} B  {2}  enc={3,-13} trusted={4,-5} lines={5,-13} {6}" -f $n, $fi.Length, $fi.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'), $shape.Encoding, $shape.Trusted, $linesTxt, $inv["$ch/$n"].Sha)
        if (-not $shape.Trusted) { W ("      NOTE: " + $shape.Note) }
    }
}

W ""
W "---- 1b 版本号与清单条目数 ----"
foreach ($ch in $channels) {
    $vp = Join-Path $Master "$ch\version.txt"
    $v = [IO.File]::ReadAllText($vp)
    $raw = [IO.File]::ReadAllBytes($vp)
    $hasNl = ($raw.Length -gt 0 -and ($raw[-1] -eq 0x0A -or $raw[-1] -eq 0x0D))
    $mp = Join-Path $Master "$ch\files.txt"
    $entries = 0; $comments = 0
    foreach ($ln in [IO.File]::ReadAllLines($mp)) {
        $t = $ln.Trim()
        if ($t -eq '') { continue }
        if ($t.StartsWith('#')) { $comments++; continue }
        $entries++
    }
    W ("  {0,-13} version.txt=[{1}]  raw={2}B trailingEOL={3}  manifest entries={4} commentLines={5}" -f $ch, $v.Replace("`r", '\r').Replace("`n", '\n'), $raw.Length, $hasNl, $entries, $comments)
}

# ---------------- 2 每通道签名自洽 ----------------
W ""
W "---- 2 各通道「自己清单 + 自己版本号 + 自己签名」是否自洽 ----"
foreach ($ch in $channels) {
    $vp = Join-Path $Master "$ch\version.txt"
    $mp = Join-Path $Master "$ch\files.txt"
    $sp = Join-Path $Master "$ch\files.txt.sig"
    if (-not (Test-Path -LiteralPath $sp)) { W ("  [{0}] 无 files.txt.sig，跳过" -f $ch); continue }
    $v = [IO.File]::ReadAllText($vp)
    $r = Get-SigOk -manifest $mp -sigFile $sp -version $v
    W ("  [{0,-13}] sigBytes={1} verify={2} canonSha={3}" -f $ch, $r.SigBytes, $r.Ok, $r.CanonSha)
    Check $r.Ok ("{0} 通道签名与自身清单/版本号自洽" -f $ch)
}

# ---------------- 3 通道间清单差异 ----------------
W ""
W "---- 3 通道间 files.txt 逐行差异 ----"
function Get-ManifestLines([string]$p) { $a = New-Object System.Collections.Generic.List[string]; foreach ($ln in [IO.File]::ReadAllLines($p)) { $t = $ln.TrimEnd(); if ($t -ne '' -and -not $t.StartsWith('#')) { $a.Add($t) } }; return $a }
$M = @{}
foreach ($ch in $channels) { $M[$ch] = Get-ManifestLines (Join-Path $Master "$ch\files.txt") }
foreach ($ch in $channels) { W ("  {0,-13} 条目数={1}  首行={2}" -f $ch, $M[$ch].Count, $M[$ch][0]) }
$pairs = @(@('Launcher', 'Launcher_dev'), @('Launcher', 'Launcher_pub'), @('Launcher_dev', 'Launcher_pub'))
foreach ($pr in $pairs) {
    $a = $M[$pr[0]]; $b = $M[$pr[1]]
    $setA = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($x in $a) { [void]$setA.Add($x) }
    $setB = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($x in $b) { [void]$setB.Add($x) }
    $onlyA = 0; foreach ($x in $setA) { if (-not $setB.Contains($x)) { $onlyA++ } }
    $onlyB = 0; foreach ($x in $setB) { if (-not $setA.Contains($x)) { $onlyB++ } }
    W ("  [{0} vs {1}] {0}独有={2}  {1}独有={3}  条目差={4}" -f $pr[0], $pr[1], $onlyA, $onlyB, ($a.Count - $b.Count))
    $shown = 0
    foreach ($x in $a) {
        if (-not $setB.Contains($x)) {
            if ($shown -lt 6) { W ("      -{0}: {1}" -f $pr[0], $x) }
            $shown++
        }
    }
    if ($shown -gt 6) { W ("      ... 共 {0} 行仅存在于 {1}" -f $shown, $pr[0]) }
    $shown = 0
    foreach ($x in $b) {
        if (-not $setA.Contains($x)) {
            if ($shown -lt 6) { W ("      +{0}: {1}" -f $pr[1], $x) }
            $shown++
        }
    }
    if ($shown -gt 6) { W ("      ... 共 {0} 行仅存在于 {1}" -f $shown, $pr[1]) }
}

# ---------------- 4 清单 ↔ 实体（体积全量 + <1MiB 逐件哈希）----------------
W ""
W "---- 4 各通道清单 ↔ 实体比对（体积全量；<1MiB 逐件哈希）----"
$entRoot = @{ 'Launcher' = 'updates'; 'Launcher_dev' = 'updates_dev'; 'Launcher_pub' = 'updates' }
foreach ($ch in $channels) {
    $root = Join-Path $Master $entRoot[$ch]
    $mp = Join-Path $Master "$ch\files.txt"
    $n = 0; $miss = 0; $sizeDiff = 0; $hashDiff = 0; $hashed = 0; $bigSkipped = 0
    $sample = New-Object System.Collections.Generic.List[string]
    foreach ($ln in [IO.File]::ReadAllLines($mp)) {
        $t = $ln.Trim()
        if ($t -eq '' -or $t.StartsWith('#')) { continue }
        $parts = $t.Split('|')
        if ($parts.Count -lt 3) { continue }
        $rel = $parts[0]; $size = [int64]$parts[1]; $sha = $parts[2]
        $n++
        $full = Join-Path $root ($rel -replace '/', '\')
        if (-not (Test-Path -LiteralPath $full)) {
            $miss++; if ($sample.Count -lt 6) { $sample.Add("MISSING $rel") }; continue
        }
        $fi = Get-Item -LiteralPath $full
        if ($fi.Length -ne $size) {
            $sizeDiff++; if ($sample.Count -lt 6) { $sample.Add("SIZE $rel  reg=$size act=$($fi.Length)") }; continue
        }
        if ($fi.Length -lt 1048576) {
            $hashed++
            if ((Get-Sha $full) -ne $sha.ToUpperInvariant()) { $hashDiff++; if ($sample.Count -lt 6) { $sample.Add("HASH $rel") } }
        }
        else { $bigSkipped++ }
    }
    W ("  [{0,-13}] 实体根={1}  条目={2} 缺失={3} 体积不符={4} 哈希不符={5} 哈希件数={6} 大件仅比体积={7}" -f $ch, $entRoot[$ch], $n, $miss, $sizeDiff, $hashDiff, $hashed, $bigSkipped)
    foreach ($s in $sample) { W ("      ! " + $s) }
}

# ---------------- 5 G22-364 六件复算 ----------------
W ""
W "---- 5 G22-364 待发布/回滚六件复算（对照 G22-365 记录值）----"
$six = @(
    @{ rel = 'payload\files.txt'; b = 177797; h = '7B2639660FC6F0A1A6CE3F35E2331E7E47730D9B49E474BE29EEED2984523EDA' }
    @{ rel = 'payload\files.txt.sig'; b = 344; h = '4DD3B44F0AC081013C03790419FCD50C8D0603B31F79DA55C6AA6F434972CAA9' }
    @{ rel = 'payload\npcinfo.china.txt'; b = 71648; h = 'C9ACBFF1F304DC0BBA4E5319F1F0C0B7682E22CE1A20F2D247D2E5EC9D746D59' }
    @{ rel = 'payload_rollback\files.txt.BEFORE'; b = 177797; h = 'EB1B95FD958AB6D0E1D9B920AB22428C4FEB7E1E727265EC43CB0268D7492885' }
    @{ rel = 'payload_rollback\files.txt.sig.BEFORE'; b = 344; h = '3AE03D0C09DB478C272C3B2F5540D4F7A2A1011ACDA8324504F684EDE3CE881B' }
    @{ rel = 'payload_rollback\npcinfo.china.txt.BEFORE'; b = 71648; h = '06E8EFEC6DBEB44ED3C28737F31929D1B67B15D82299F9160B3EA498C73DE3D0' }
)
foreach ($e in $six) {
    $p = Join-Path $Deploy364 $e.rel
    if (-not (Test-Path -LiteralPath $p)) { Check $false "缺件 $($e.rel)"; continue }
    $fi = Get-Item -LiteralPath $p
    $h = Get-Sha $p
    Check (($fi.Length -eq $e.b) -and ($h -eq $e.h)) ("{0}  {1}B  {2}" -f $e.rel, $fi.Length, $h)
}

W ""
W "---- 5b payload 三件与生产现役/回滚件的关系 ----"
$pairsSix = @(
    @{ a = 'payload\files.txt'; b = 'payload_rollback\files.txt.BEFORE'; label = 'files.txt payload vs BEFORE' }
    @{ a = 'payload\files.txt.sig'; b = 'payload_rollback\files.txt.sig.BEFORE'; label = 'sig payload vs BEFORE' }
    @{ a = 'payload\npcinfo.china.txt'; b = 'payload_rollback\npcinfo.china.txt.BEFORE'; label = 'npcinfo payload vs BEFORE' }
    @{ a = 'payload_rollback\files.txt.BEFORE'; b = (Join-Path $Master 'Launcher\files.txt'); label = 'BEFORE files.txt vs 现役 Launcher\files.txt' }
    @{ a = 'payload_rollback\files.txt.sig.BEFORE'; b = (Join-Path $Master 'Launcher\files.txt.sig'); label = 'BEFORE sig vs 现役 Launcher\files.txt.sig' }
    @{ a = 'payload_rollback\npcinfo.china.txt.BEFORE'; b = (Join-Path $Master 'updates\data\local\xml\npcinfo.china.txt'); label = 'BEFORE npcinfo vs 现役 updates\...\npcinfo' }
)
foreach ($e in $pairsSix) {
    $pa = if ([IO.Path]::IsPathRooted($e.a)) { $e.a } else { Join-Path $Deploy364 $e.a }
    $pb = if ([IO.Path]::IsPathRooted($e.b)) { $e.b } else { Join-Path $Deploy364 $e.b }
    $ha = Get-Sha $pa; $hb = Get-Sha $pb
    $same = ($ha -eq $hb)
    W ("  {0,-58} same={1}  {2}" -f $e.label, $same, $ha)
    if ($e.label -like 'BEFORE * vs 现役*') { Check $same ("回滚件与现役一致：{0}" -f $e.label) }
}

W ""
W "---- 5c payload 清单签名（用现役版本号 1.5.99）----"
$sigR = Get-SigOk -manifest (Join-Path $Deploy364 'payload\files.txt') -sigFile (Join-Path $Deploy364 'payload\files.txt.sig') -version ([IO.File]::ReadAllText((Join-Path $Master 'Launcher\version.txt')))
Check $sigR.Ok ("payload files.txt.sig 对 payload files.txt + version 1.5.99 验签通过（sigBytes={0}）" -f $sigR.SigBytes)

# ---------------- 6 G22-364 脚本复算与静态断言 ----------------
W ""
W "---- 6 G22-364 四脚本 + check_manifest 哈希复算（对照 G22-365 记录）----"
$scripts = @(
    @{ rel = 'apply.ps1'; b = 8874; h = 'ECF772843032DC5969D790F2C098EE040078EE0A74F31BC0EAC402B93D2D3FE0' }
    @{ rel = 'rollback.ps1'; b = 6437; h = '704D7E6DDDDF220327BA81E5BB820C11D8B7F99B5CD2DFAF11666A9815BA7DF6' }
    @{ rel = 'verify.ps1'; b = 5192; h = '3B0AD4B11ED7A494A9657958ABB9BC367A3AD8500FCA3B3E66F34BE55DC75EF0' }
    @{ rel = 'run_sandbox_tests.ps1'; b = 12172; h = 'E20CE8DFA7A1B8D773EC99EC2A4D83CEAD72117C9CD28FA5D88E84E1B52C12E3' }
    @{ rel = 'work\check_manifest.ps1'; b = 1953; h = '32687682B0D46C9C6CE23D881DF2F683E22707870608204C1AA209C6D32717D2' }
)
foreach ($s in $scripts) {
    $p = Join-Path $Deploy364 $s.rel
    if (-not (Test-Path -LiteralPath $p)) { Check $false "缺脚本 $($s.rel)"; continue }
    $fi = Get-Item -LiteralPath $p; $h = Get-Sha $p
    Check (($fi.Length -eq $s.b) -and ($h -eq $s.h)) ("{0}  {1}B  {2}" -f $s.rel, $fi.Length, $h)
}

W ""
W "---- 6b 脚本关键行为静态断言（文本包含判断，不改文件）----"
$applyTxt = [IO.File]::ReadAllText((Join-Path $Deploy364 'apply.ps1'))
$rbTxt = [IO.File]::ReadAllText((Join-Path $Deploy364 'rollback.ps1'))
$vTxt = [IO.File]::ReadAllText((Join-Path $Deploy364 'verify.ps1'))
Check ($applyTxt -match 'if \(\$NoAtomic -and -not \$isSandbox\)') 'apply.ps1：正式路径禁止 -NoAtomic（抛错退出）'
Check ($rbTxt -match 'if \(\$NoAtomic -and -not \$isSandbox\)') 'rollback.ps1：正式路径禁止 -NoAtomic'
Check ($applyTxt -match 'version.txt=\$v 与预期 \$GV 不符') 'apply.ps1：预检强制 version.txt = 1.5.99（不升版本）'
Check ($applyTxt -match "target 哈希非 BEFORE 也非 AFTER|目标哈希为第三种状态") 'apply.ps1：目标必须 BEFORE/AFTER 二态，第三种状态拒绝执行'
Check ($applyTxt -match '备份哈希不符') 'apply.ps1：写前备份并校验备份哈希'
Check ($applyTxt -match '\[IO.File\]::Replace') 'apply.ps1：原子替换（File.Replace，非覆盖写）'
Check ($applyTxt -match '后续项不再处理') 'apply.ps1：异常即停止后续项'
Check ($applyTxt -match 'if \(\$codes -contains ''UNKNOWN''\)') 'apply.ps1：存在 UNKNOWN 时返回退出码 2'
Check ($rbTxt -match '回滚件哈希不符') 'rollback.ps1：回滚源哈希必须等于 BEFORE'
Check ($vTxt -match '篡改负例') 'verify.ps1：内含签名篡改负例'
$order = @()
foreach ($id in 'npcinfo', 'files', 'sig') { $order += [array]::IndexOf(($applyTxt -split "`n"), (($applyTxt -split "`n") | Where-Object { $_ -match "Id='$id'" } | Select-Object -First 1)) }
Check ($applyTxt.IndexOf("Id='npcinfo'") -lt $applyTxt.IndexOf("Id='files'") -and $applyTxt.IndexOf("Id='files'") -lt $applyTxt.IndexOf("Id='sig'")) 'apply.ps1 写入顺序：npcinfo 实体 → files.txt → files.txt.sig'
Check ($rbTxt.IndexOf("Id='sig'") -lt $rbTxt.IndexOf("Id='files'") -and $rbTxt.IndexOf("Id='files'") -lt $rbTxt.IndexOf("Id='npcinfo'")) 'rollback.ps1 回滚顺序与 apply 相反'

# ---------------- 7 cleanup / removed 内容 ----------------
W ""
W "---- 7 cleanup.txt / removed.txt 内容（只读打印，便于判定历史残留）----"
foreach ($ch in $channels) {
    foreach ($n in 'cleanup.txt', 'removed.txt') {
        $p = Join-Path $Master "$ch\$n"
        if (-not (Test-Path -LiteralPath $p)) { W ("  [{0}] {1} : MISSING" -f $ch, $n); continue }
        $shape = Get-TextShape367 -Path $p
        W ("  [{0}] {1}  {2}B  enc={3} trusted={4} lines={5} sha={6}" -f $ch, $n, $shape.Bytes, $shape.Encoding, $shape.Trusted, $shape.Lines, (Get-Sha $p))
        if ($shape.Trusted -and $shape.Lines -le 40) {
            $i = 0
            foreach ($ln in ([IO.File]::ReadAllLines($p))) { $i++; if ($i -gt 40) { break }; if ($ln.Trim() -ne '') { W ("      {0,3}| {1}" -f $i, $ln) } }
        }
    }
}

# ---------------- 8 结论 ----------------
W ""
W "---- 8 结论 ----"
W ("  FAIL 项 = {0}" -f $fail)
if ($fail -eq 0) { W "  审计判定：PASS（只读盘点范围内）" } else { W "  审计判定：FAIL（见上方 [FAIL] 行）" }
[IO.File]::WriteAllText($OutFile, $sb.ToString(), (New-Object Text.UTF8Encoding($false)))
W ("  已写出：{0}" -f $OutFile)
if ($fail -gt 0) { exit 1 } else { exit 0 }

