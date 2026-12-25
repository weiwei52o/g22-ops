# G22-365 独立复核审计（只读）：不复用 G22-364 的结论数值，全部现算
# 输出：AUDIT.txt（同目录）
$ErrorActionPreference = 'Stop'
$out = @()
function W($s) { $script:out += $s; Write-Host $s }
function SH([string]$p) { if (-not (Test-Path -LiteralPath $p)) { return 'MISSING' }; (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToUpperInvariant() }

$pkg = 'D:\G22_CENTER\07_Deploy\G22-364'
$ms = 'D:\G22_CENTER\01_Server\Production\_master'
$upd = Join-Path $ms 'updates'
$pub = 'D:\G22_CENTER\04_Repository\g22-ops\tools\launcher_signing\launcher_pubkey.b64'
$cli = 'D:\G22_CENTER\02_Client\Client'

W "=== G22-365 独立复核审计 $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') ==="

# ---------- 1 待发布三件：字节数/哈希/BOM/CRLF ----------
W ""
W "---- 1. payload 三件（现算） ----"
$files = 'files.txt', 'files.txt.sig', 'npcinfo.china.txt'
foreach ($f in $files) {
    $p = Join-Path $pkg "payload\$f"
    $b = [IO.File]::ReadAllBytes($p)
    $bom = ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF)
    $crlf = 0; $lf = 0
    for ($i = 0; $i -lt $b.Length; $i++) {
        if ($b[$i] -eq 0x0A) { $lf++; if ($i -gt 0 -and $b[$i - 1] -eq 0x0D) { $crlf++ } }
    }
    $lines = 0; if ($b.Length -gt 0) { $lines = $lf; if ($b[$b.Length - 1] -ne 0x0A) { $lines++ } }
    W ("  {0,-20} {1,9} B  {2}  BOM={3}  LF={4} CRLF={5} lines={6}  mtime={7}" -f $f, $b.Length, (SH $p), $bom, $lf, $crlf, $lines, (Get-Item $p).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
}

# ---------- 2 正式目标路径与 BEFORE 状态 ----------
W ""
W "---- 2. 正式目标（生产现役，应仍为 BEFORE） ----"
$targets = @(
    @{ id = 'npcinfo'; rel = 'updates\data\local\xml\npcinfo.china.txt' }
    @{ id = 'files'; rel = 'Launcher\files.txt' }
    @{ id = 'sig'; rel = 'Launcher\files.txt.sig' }
)
foreach ($t in $targets) {
    $p = Join-Path $ms $t.rel
    $it = Get-Item -LiteralPath $p
    W ("  {0,-8} {1}`n           {2} B  {3}  mtime={4}" -f $t.id, $p, $it.Length, (SH $p), $it.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
    $rb = Join-Path $pkg ("payload_rollback\" + $(if ($t.id -eq 'npcinfo') { 'npcinfo.china.txt.BEFORE' } elseif ($t.id -eq 'files') { 'files.txt.BEFORE' } else { 'files.txt.sig.BEFORE' }))
    W ("           回滚件 {0} B {1}  与现役一致={2}" -f (Get-Item $rb).Length, (SH $rb), ((SH $rb) -eq (SH $p)))
}

# ---------- 3 签名独立验证（自实现 canonical，不调用 364 的 verify.ps1） ----------
W ""
W "---- 3. 签名验证（启动器公钥，独立实现） ----"
$rsa = New-Object Security.Cryptography.RSACryptoServiceProvider
$px = Get-Content -LiteralPath $pub -Raw
if ($px -notmatch '<RSAKeyValue>') { $px = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($px.Trim())) }
$rsa.FromXmlString($px)
W ("  公钥 KeySize = {0}" -f $rsa.KeySize)

function Test-Sig([string]$manifest, [string]$sigfile, [string]$ver) {
    $sha = (([BitConverter]::ToString(([Security.Cryptography.SHA256]::Create()).ComputeHash([IO.File]::ReadAllBytes($manifest))) -replace '-', '')).ToLowerInvariant()
    $sigRaw = [IO.File]::ReadAllText($sigfile)
    $hasCR = $sigRaw.Contains("`r"); $hasLF = $sigRaw.Contains("`n")
    $sig = [Convert]::FromBase64String($sigRaw.Trim())
    $ok = $rsa.VerifyData([Text.Encoding]::UTF8.GetBytes("G20S2-MANIFEST`n$ver`n$sha"), 'SHA256', $sig)
    return [pscustomobject]@{ Sha = $sha; SigLen = $sig.Length; Ok = $ok; SigHasCR = $hasCR; SigHasLF = $hasLF; SigTextLen = $sigRaw.Length }
}

$ver = ([IO.File]::ReadAllText((Join-Path $ms 'Launcher\version.txt'))).Trim()
W ("  现役 version.txt = '{0}'" -f $ver)
$r1 = Test-Sig (Join-Path $pkg 'payload\files.txt') (Join-Path $pkg 'payload\files.txt.sig') $ver
W ("  payload 清单+签名: sha={0} sig={1}B ok={2} sig含CR={3} 含LF={4} 文本={5}B" -f $r1.Sha, $r1.SigLen, $r1.Ok, $r1.SigHasCR, $r1.SigHasLF, $r1.SigTextLen)
$r2 = Test-Sig (Join-Path $ms 'Launcher\files.txt') (Join-Path $ms 'Launcher\files.txt.sig') $ver
W ("  现役 清单+签名:   sha={0} sig={1}B ok={2}" -f $r2.Sha, $r2.SigLen, $r2.Ok)

# 篡改负例（把 payload 清单某字节翻转后应为 False；不改原文件）
$tmp = Join-Path $env:TEMP 'g365_tamper.txt'
$bb = [IO.File]::ReadAllBytes((Join-Path $pkg 'payload\files.txt')); $bb[200] = $bb[200] -bxor 0x01
[IO.File]::WriteAllBytes($tmp, $bb)
$r3 = Test-Sig $tmp (Join-Path $pkg 'payload\files.txt.sig') $ver
Remove-Item $tmp -Force
W ("  篡改负例(翻1位): ok={0}（必须 False）" -f $r3.Ok)

# ---------- 4 清单与实体一致性（现算，含部署后模拟） ----------
W ""
W "---- 4. 清单 ↔ 实体（1639 条，size→sha） ----"
function Check-Manifest([string]$manifest, [hashtable]$override) {
    $bad = @(); $n = 0
    foreach ($line in [IO.File]::ReadAllLines($manifest)) {
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        $parts = $line.Split('|')
        if ($parts.Count -lt 3) { continue }
        if ($parts[1] -notmatch '^\d+$') { continue }   # 跳过表头/非数据行
        $rel = $parts[0]; $sz = [int64]$parts[1]; $sha = $parts[2].Trim().ToLowerInvariant()
        $n++
        $full = Join-Path $upd ($rel -replace '/', '\')
        if ($override -and $override.ContainsKey($rel)) { $full = $override[$rel] }
        if (-not (Test-Path -LiteralPath $full)) { $bad += "$rel MISSING"; continue }
        if ((Get-Item -LiteralPath $full).Length -ne $sz) { $bad += ("{0} SIZE {1}->{2}" -f $rel, $sz, (Get-Item -LiteralPath $full).Length); continue }
        $h = (SH $full).ToLowerInvariant()
        if ($h -ne $sha) { $bad += ("{0} HASH reg={1} act={2}" -f $rel, $sha, $h) }
    }
    return [pscustomobject]@{ Entries = $n; Bad = $bad }
}
$cBefore = Check-Manifest (Join-Path $ms 'Launcher\files.txt') $null
W ("  现役清单 vs 现役实体: {0} 条, 不一致 {1}" -f $cBefore.Entries, $cBefore.Bad.Count)
$cBefore.Bad | ForEach-Object { W ("     - " + $_) }
$cAfterWithEntity = Check-Manifest (Join-Path $pkg 'payload\files.txt') @{ 'data/local/xml/npcinfo.china.txt' = (Join-Path $pkg 'payload\npcinfo.china.txt') }
W ("  新清单 + 包内 npcinfo 实体（部署后模拟）: {0} 条, 不一致 {1}" -f $cAfterWithEntity.Entries, $cAfterWithEntity.Bad.Count)
$cAfterWithEntity.Bad | ForEach-Object { W ("     - " + $_) }
$cNewOnly = Check-Manifest (Join-Path $pkg 'payload\files.txt') $null
W ("  新清单 + 现役实体（仅换清单）: 不一致 {0}" -f $cNewOnly.Bad.Count)
$cNewOnly.Bad | ForEach-Object { W ("     - " + $_) }

# ---------- 5 files.txt 逐行差异 ----------
W ""
W "---- 5. files.txt 逐行差异（现役 vs payload） ----"
$a = [IO.File]::ReadAllLines((Join-Path $ms 'Launcher\files.txt'))
$b2 = [IO.File]::ReadAllLines((Join-Path $pkg 'payload\files.txt'))
W ("  行数 BEFORE={0} AFTER={1}" -f $a.Count, $b2.Count)
$diff = 0
for ($i = 0; $i -lt [Math]::Min($a.Count, $b2.Count); $i++) {
    if ($a[$i] -ne $b2[$i]) {
        $diff++
        W ("  L{0}`n    BEFORE: {1}`n    AFTER : {2}" -f ($i + 1), $a[$i], $b2[$i])
    }
}
W ("  差异行数 = {0}" -f $diff)

# ---------- 6 npcinfo 实体差异本质 ----------
W ""
W "---- 6. npcinfo 两版内容差异（清单/母本 c9acbff1 vs 现役实体 06e8efec） ----"
$newN = [IO.File]::ReadAllLines((Join-Path $pkg 'payload\npcinfo.china.txt'))
$oldN = [IO.File]::ReadAllLines((Join-Path $ms 'updates\data\local\xml\npcinfo.china.txt'))
W ("  行数 new={0} old={1}" -f $newN.Count, $oldN.Count)
$dd = 0
for ($i = 0; $i -lt [Math]::Min($newN.Count, $oldN.Count); $i++) {
    if ($newN[$i] -ne $oldN[$i]) { $dd++; if ($dd -le 3) { W ("  L{0}`n    OLD: {1}`n    NEW: {2}" -f ($i + 1), $oldN[$i], $newN[$i]) } }
}
W ("  内容差异行数 = {0}" -f $dd)
W ("  包内 npcinfo 与客户端母本一致 = {0}" -f ((SH (Join-Path $pkg 'payload\npcinfo.china.txt')) -eq (SH (Join-Path $cli 'data\local\xml\npcinfo.china.txt'))))

# ---------- 7 三通道快照 ----------
W ""
W "---- 7. 三通道状态 ----"
foreach ($ch in 'Launcher', 'Launcher_dev', 'Launcher_pub') {
    $f = Join-Path $ms "$ch\files.txt"; $v = Join-Path $ms "$ch\version.txt"
    $ln = [IO.File]::ReadAllLines($f)
    $np = $ln | Where-Object { $_ -match 'npcinfo\.china\.txt' } | Select-Object -First 1
    $sk = $ln | Where-Object { $_ -match 'SkillLevelDescription\.china\.txt' } | Select-Object -First 1
    W ("  {0}: {1}B {2}行 ver={3} mtime={4}" -f $ch, (Get-Item $f).Length, $ln.Count, ([IO.File]::ReadAllText($v)).Trim(), (Get-Item $f).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
    W ("     npcinfo : {0}" -f $np)
    W ("     skilllvl: {0}" -f $sk)
}

# ---------- 8 脚本存在性与哈希 ----------
W ""
W "---- 8. 364 脚本（复核对象） ----"
foreach ($s in 'apply.ps1', 'rollback.ps1', 'verify.ps1', 'run_sandbox_tests.ps1', 'work\check_manifest.ps1') {
    $p = Join-Path $pkg $s
    W ("  {0,-24} {1,6}B {2}" -f $s, (Get-Item $p).Length, (SH $p))
}

[IO.File]::WriteAllLines((Join-Path $PSScriptRoot 'AUDIT.txt'), $out, (New-Object Text.UTF8Encoding($false)))
Write-Host ""
Write-Host "AUDIT 已写出"
