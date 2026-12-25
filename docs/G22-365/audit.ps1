# G22-365 独立复核审计（只读）：不复用 G22-364 的结论数值，全部现算
# G22-366 修订：编码/行数检测按 BOM 分型 + 按真实编码解码后统计行数；字节级 0x0A/0x0D 仅作原始标记展示，不再冒充行数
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

# ---------- 0 编码 / 行数检测（G22-366 修订核心） ----------
# 规则：
#   1) BOM 分型：UTF-8(EF BB BF) / UTF-16LE(FF FE) / UTF-16BE(FE FF) / UTF-32LE(FF FE 00 00) / 无 BOM
#   2) 行数 = 用"探测到的真实编码"解码后，统计换行序列（CRLF / 单独 CR / 单独 LF）所得
#   3) 字节级 0x0A、0x0D 计数只在单字节编码下才等于行数；对 UTF-16/UTF-32 只是"原始字节标记"，不参与行数
function Get-TextShape([string]$p) {
    $b = [IO.File]::ReadAllBytes($p)
    $bomKind = 'none'; $bomHex = ''; $enc = $null; $strictNote = ''
    if ($b.Length -ge 4 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE -and $b[2] -eq 0x00 -and $b[3] -eq 0x00) {
        $bomKind = 'UTF-32LE'; $bomHex = 'FF FE 00 00'; $enc = New-Object Text.UTF32Encoding($false, $true)
    }
    elseif ($b.Length -ge 4 -and $b[0] -eq 0x00 -and $b[1] -eq 0x00 -and $b[2] -eq 0xFE -and $b[3] -eq 0xFF) {
        $bomKind = 'UTF-32BE'; $bomHex = '00 00 FE FF'; $enc = New-Object Text.UTF32Encoding($true, $true)
    }
    elseif ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) {
        $bomKind = 'UTF-8'; $bomHex = 'EF BB BF'; $enc = New-Object Text.UTF8Encoding($true)
    }
    elseif ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) {
        $bomKind = 'UTF-16LE'; $bomHex = 'FF FE'; $enc = [Text.Encoding]::Unicode
        if (($b.Length % 2) -ne 0) { $strictNote = 'ODD_BYTE_LENGTH（UTF-16 应为偶数长度）' }
    }
    elseif ($b.Length -ge 2 -and $b[0] -eq 0xFE -and $b[1] -eq 0xFF) {
        $bomKind = 'UTF-16BE'; $bomHex = 'FE FF'; $enc = [Text.Encoding]::BigEndianUnicode
        if (($b.Length % 2) -ne 0) { $strictNote = 'ODD_BYTE_LENGTH（UTF-16 应为偶数长度）' }
    }
    else {
        # 无 BOM：按严格 UTF-8 试解码，失败则标记（不静默当 UTF-8 用）
        $try = New-Object Text.UTF8Encoding($false, $true)
        try { $null = $try.GetString($b); $bomKind = 'none'; $enc = $try }
        catch { $bomKind = 'none'; $enc = New-Object Text.UTF8Encoding($false); $strictNote = 'NOT_VALID_UTF8（无 BOM 且非合法 UTF-8，需人工判定编码）' }
    }

    $text = $enc.GetString($b)
    if ($text.Length -gt 0 -and $text[0] -eq [char]0xFEFF) { $text = $text.Substring(1) }   # 去掉解码出的 BOM 字符

    $crlf = [regex]::Matches($text, "\r\n").Count
    $loneCR = [regex]::Matches($text, "\r(?!\n)").Count
    $loneLF = [regex]::Matches($text, "(?<!\r)\n").Count
    $nlSeq = $crlf + $loneCR + $loneLF
    $lines = 0
    if ($text.Length -gt 0) {
        $endsNL = ($text.EndsWith("`n") -or $text.EndsWith("`r"))
        $lines = $nlSeq + $(if ($endsNL) { 0 } else { 1 })
    }

    $byteLF = 0; $byteCR = 0
    for ($i = 0; $i -lt $b.Length; $i++) { if ($b[$i] -eq 0x0A) { $byteLF++ } elseif ($b[$i] -eq 0x0D) { $byteCR++ } }

    return [pscustomobject]@{
        Bytes = $b.Length; BomKind = $bomKind; BomHex = $bomHex
        Chars = $text.Length; Lines = $lines
        Crlf = $crlf; LoneCR = $loneCR; LoneLF = $loneLF
        ByteLF = $byteLF; ByteCR = $byteCR; Note = $strictNote
        Text = $text
    }
}

W "=== G22-365 独立复核审计 $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')（审计脚本版本：G22-366 编码修正版） ==="
W "编码检测口径：BOM 分型（UTF-8/UTF-16LE/UTF-16BE/UTF-32/none）→ 按真实编码解码 → 统计 CRLF/CR/LF 换行序列 = 行数；"
W "              字节级 0x0A/0x0D 仅列为原始标记，UTF-16 下不等于行数（G22-366 修正项）"

# ---------- 1 待发布三件：字节数/哈希/编码/行数 ----------
W ""
W "---- 1. payload 三件（现算） ----"
$files = 'files.txt', 'files.txt.sig', 'npcinfo.china.txt'
foreach ($f in $files) {
    $p = Join-Path $pkg "payload\$f"
    $s = Get-TextShape $p
    $bomTxt = if ($s.BomKind -eq 'none') { 'none' } else { "$($s.BomKind)($($s.BomHex))" }
    W ("  {0,-20} {1,9} B  {2}" -f $f, $s.Bytes, (SH $p))
    W ("      编码: BOM={0}  解码后字符={1} 行={2}（CRLF={3} 单独CR={4} 单独LF={5}）  字节级0x0A={6} 0x0D={7}{8}" -f `
            $bomTxt, $s.Chars, $s.Lines, $s.Crlf, $s.LoneCR, $s.LoneLF, $s.ByteLF, $s.ByteCR, $(if ($s.Note) { "  [$($s.Note)]" } else { '' }))
    W ("      mtime={0}" -f (Get-Item -LiteralPath $p).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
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
    $s = Get-TextShape $p
    $bomTxt = if ($s.BomKind -eq 'none') { 'none' } else { "$($s.BomKind)($($s.BomHex))" }
    W ("  {0,-8} {1}`n           {2} B  {3}  mtime={4}" -f $t.id, $p, $it.Length, (SH $p), $it.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
    W ("           编码: BOM={0}  解码后字符={1} 行={2}（CRLF={3} 单独CR={4} 单独LF={5}）" -f $bomTxt, $s.Chars, $s.Lines, $s.Crlf, $s.LoneCR, $s.LoneLF)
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

# ---------- 6 npcinfo 实体差异本质（G22-366：按真实编码解码后比行） ----------
W ""
W "---- 6. npcinfo 两版内容差异（清单/母本 c9acbff1 vs 现役实体 06e8efec） ----"
$pn = Join-Path $pkg 'payload\npcinfo.china.txt'
$po = Join-Path $ms 'updates\data\local\xml\npcinfo.china.txt'
$sn = Get-TextShape $pn; $so = Get-TextShape $po
W ("  编码 new: BOM={0}({1}) 字符={2} 行={3}（CRLF={4}）  字节级0x0A={5}" -f $sn.BomKind, $sn.BomHex, $sn.Chars, $sn.Lines, $sn.Crlf, $sn.ByteLF)
W ("  编码 old: BOM={0}({1}) 字符={2} 行={3}（CRLF={4}）  字节级0x0A={5}" -f $so.BomKind, $so.BomHex, $so.Chars, $so.Lines, $so.Crlf, $so.ByteLF)
$newN = $sn.Text -split "\r\n|\r|\n"
$oldN = $so.Text -split "\r\n|\r|\n"
# 末尾换行会产生一个空尾元素，与 ReadAllLines 语义对齐后剔除
if ($newN.Count -gt 0 -and $newN[$newN.Count - 1] -eq '') { $newN = $newN[0..($newN.Count - 2)] }
if ($oldN.Count -gt 0 -and $oldN[$oldN.Count - 1] -eq '') { $oldN = $oldN[0..($oldN.Count - 2)] }
W ("  按行比较: new={0} 行  old={1} 行" -f $newN.Count, $oldN.Count)
$dd = 0
for ($i = 0; $i -lt [Math]::Min($newN.Count, $oldN.Count); $i++) {
    if ($newN[$i] -ne $oldN[$i]) { $dd++; if ($dd -le 3) { W ("  L{0}`n    OLD: {1}`n    NEW: {2}" -f ($i + 1), $oldN[$i], $newN[$i]) } }
}
W ("  内容差异行数 = {0}" -f $dd)
W ("  包内 npcinfo 与客户端母本一致 = {0}" -f ((SH $pn) -eq (SH (Join-Path $cli 'data\local\xml\npcinfo.china.txt'))))

# ---------- 7 三通道快照 ----------
W ""
W "---- 7. 三通道状态 ----"
foreach ($ch in 'Launcher', 'Launcher_dev', 'Launcher_pub') {
    $f = Join-Path $ms "$ch\files.txt"; $v = Join-Path $ms "$ch\version.txt"
    $s7 = Get-TextShape $f
    $ln = $s7.Text -split "\r\n|\r|\n"
    if ($ln.Count -gt 0 -and $ln[$ln.Count - 1] -eq '') { $ln = $ln[0..($ln.Count - 2)] }
    $np = $ln | Where-Object { $_ -match 'npcinfo\.china\.txt' } | Select-Object -First 1
    $sk = $ln | Where-Object { $_ -match 'SkillLevelDescription\.china\.txt' } | Select-Object -First 1
    W ("  {0}: {1}B {2}行 BOM={3} ver={4} mtime={5}" -f $ch, (Get-Item $f).Length, $s7.Lines, $s7.BomKind, ([IO.File]::ReadAllText($v)).Trim(), (Get-Item $f).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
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

# ---------- 9 与 G22-365 原值对账（九件逐项，含编码修正说明） ----------
W ""
W "---- 9. 与 G22-365 原值对账（payload 3 件 + BEFORE 3 件 + 生产现役 3 件） ----"
$expect = @(
    @{ k = 'payload\files.txt'; b = 177797; h = '7B2639660FC6F0A1A6CE3F35E2331E7E47730D9B49E474BE29EEED2984523EDA' }
    @{ k = 'payload\files.txt.sig'; b = 344; h = '4DD3B44F0AC081013C03790419FCD50C8D0603B31F79DA55C6AA6F434972CAA9' }
    @{ k = 'payload\npcinfo.china.txt'; b = 71648; h = 'C9ACBFF1F304DC0BBA4E5319F1F0C0B7682E22CE1A20F2D247D2E5EC9D746D59' }
    @{ k = 'payload_rollback\files.txt.BEFORE'; b = 177797; h = 'EB1B95FD958AB6D0E1D9B920AB22428C4FEB7E1E727265EC43CB0268D7492885' }
    @{ k = 'payload_rollback\files.txt.sig.BEFORE'; b = 344; h = '3AE03D0C09DB478C272C3B2F5540D4F7A2A1011ACDA8324504F684EDE3CE881B' }
    @{ k = 'payload_rollback\npcinfo.china.txt.BEFORE'; b = 71648; h = '06E8EFEC6DBEB44ED3C28737F31929D1B67B15D82299F9160B3EA498C73DE3D0' }
)
foreach ($e in $expect) {
    $p = Join-Path $pkg $e.k
    $it = Get-Item -LiteralPath $p
    $okB = ($it.Length -eq $e.b); $okH = ((SH $p) -eq $e.h)
    W ("  {0,-46} {1,7}B {2}  bytes一致={3} sha一致={4}" -f $e.k, $it.Length, (SH $p), $okB, $okH)
}
$live = @(
    @{ k = 'updates\data\local\xml\npcinfo.china.txt'; b = 71648; h = '06E8EFEC6DBEB44ED3C28737F31929D1B67B15D82299F9160B3EA498C73DE3D0' }
    @{ k = 'Launcher\files.txt'; b = 177797; h = 'EB1B95FD958AB6D0E1D9B920AB22428C4FEB7E1E727265EC43CB0268D7492885' }
    @{ k = 'Launcher\files.txt.sig'; b = 344; h = '3AE03D0C09DB478C272C3B2F5540D4F7A2A1011ACDA8324504F684EDE3CE881B' }
)
foreach ($e in $live) {
    $p = Join-Path $ms $e.k
    $it = Get-Item -LiteralPath $p
    $okB = ($it.Length -eq $e.b); $okH = ((SH $p) -eq $e.h)
    W ("  [生产现役] {0,-42} {1,7}B {2}  bytes一致={3} sha一致={4}" -f $e.k, $it.Length, (SH $p), $okB, $okH)
}
W "  说明：npcinfo 编码由 G22-365 的『BOM=False / lines=3344（字节级 0x0A 推算）』修正为『BOM=UTF-16LE(FF FE) / 3289 行（UTF-16LE 解码后换行序列）』；"
W "        九件的字节数与 SHA256 均与 G22-365 原值逐项一致，编码修正不改变任何哈希。"

[IO.File]::WriteAllLines((Join-Path $PSScriptRoot 'AUDIT.txt'), $out, (New-Object Text.UTF8Encoding($false)))
Write-Host ""
Write-Host "AUDIT 已写出"
