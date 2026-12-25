# G22-367 A 段补充证据：把 G22-365/366 版 Get-TextShape 原样搬过来跑同一批样本，
# 证明旧实现对"无 BOM 且非合法 UTF-8""UTF-16 奇数长度"仍然给出行数（= 可信假象）。
# 只读，不改动 docs/G22-365 里的原件。
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'TextShape367.ps1')

# ---- 以下函数体逐字取自 docs\G22-365\audit.ps1（G22-366 修正版），仅函数名加 Legacy 后缀 ----
function Get-TextShapeLegacy([string]$p) {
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
        $try = New-Object Text.UTF8Encoding($false, $true)
        try { $null = $try.GetString($b); $bomKind = 'none'; $enc = $try }
        catch { $bomKind = 'none'; $enc = New-Object Text.UTF8Encoding($false); $strictNote = 'NOT_VALID_UTF8（无 BOM 且非合法 UTF-8，需人工判定编码）' }
    }

    $text = $enc.GetString($b)
    if ($text.Length -gt 0 -and $text[0] -eq [char]0xFEFF) { $text = $text.Substring(1) }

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

$dir = Join-Path $PSScriptRoot 'samples'
$targets = '04_gbk_nobom.txt', '05_utf8_truncated.txt', '11_utf16le_odd.txt', '12_empty.txt'
"==== 旧实现（G22-365/366 Get-TextShape）在同一批样本上的行为 $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') ===="
"{0,-26} {1,-14} {2,-8} {3,-8} {4}" -f 'case','bomKind','lines','trusted','note'
foreach ($t in $targets) {
    $p = Join-Path $dir $t
    if (-not (Test-Path -LiteralPath $p)) { "  缺样本: $t"; continue }
    $r = Get-TextShapeLegacy $p
    $n = Get-TextShape367 -Path $p
    "{0,-26} {1,-14} {2,-8} {3,-8} {4}" -f $t, $r.BomKind, $r.Lines, '(无此字段)', $r.Note
    "    -> G22-367 实现: encoding=$($n.Encoding) trusted=$($n.Trusted) lines=$(if ($null -eq $n.Lines) { 'n/a' } else { $n.Lines }) note=$($n.Note)"
}
""
'结论：旧实现遇到「无 BOM 非 UTF-8」和「UTF-16 奇数长度」仍返回具体行数（没有 UNKNOWN / 不可信标记），'
'      审计脚本调用方无法区分「可信行数」与「乱码行数」——这正是 G22-367 A.1/A.2 要求修掉的点。'
