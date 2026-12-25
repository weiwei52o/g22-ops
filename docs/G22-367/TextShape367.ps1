# G22-367 文本形态探测（唯一实现，供 audit367.ps1 与 encoding_boundary_tests.ps1 共同 dot-source）
# 与 G22-365/366 版 Get-TextShape 的差别（G22-367 A 段要求）：
#   1) 无 BOM 且严格 UTF-8 解码失败 -> Encoding='UNKNOWN'，Trusted=$false，Chars/Lines 一律 $null
#      旧版会退回"非抛异常 UTF-8"解码并照样给出行数，等于用乱码行数冒充可信结果。
#   2) UTF-16/UTF-32 长度不是码元整数倍 -> Trusted=$false（ODD_BYTE_LENGTH），不给可信行数。
#   3) BOM 分型顺序固定为 4 字节(UTF-32LE/BE) -> 3 字节(UTF-8) -> 2 字节(UTF-16LE/BE)，
#      防止 FF FE 00 00 被当成 UTF-16LE（那样会把 NUL 当正文，行数全错）。
#   4) 空文件单列 EMPTY，行数 0 且可信；BOM-only 文件行数 0。
#   5) 行数 = 解码后 CRLF / 单独 CR / 单独 LF 的换行序列数（末尾非换行 +1）。

function Get-TextShape367 {
    param([Parameter(Mandatory=$true)][string]$Path)

    $b = [IO.File]::ReadAllBytes($Path)
    $len = $b.Length
    $o = [ordered]@{
        Path = $Path; Bytes = $len; BomHex = ''; Encoding = 'UNKNOWN'; Trusted = $false
        Chars = $null; Lines = $null; Crlf = $null; LoneCR = $null; LoneLF = $null
        ByteLF = 0; ByteCR = 0; Note = ''
    }

    $byteLF = 0; $byteCR = 0
    for ($i = 0; $i -lt $len; $i++) { if ($b[$i] -eq 0x0A) { $byteLF++ } elseif ($b[$i] -eq 0x0D) { $byteCR++ } }
    $o.ByteLF = $byteLF; $o.ByteCR = $byteCR

    if ($len -eq 0) {
        $o.Encoding = 'EMPTY'; $o.Trusted = $true; $o.Chars = 0; $o.Lines = 0
        $o.Crlf = 0; $o.LoneCR = 0; $o.LoneLF = 0; $o.Note = 'EMPTY_FILE'
        return [pscustomobject]$o
    }

    $enc = $null; $bomLen = 0; $note = ''

    # ---- BOM 分型（顺序敏感：先 4 字节）----
    if ($len -ge 4 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE -and $b[2] -eq 0x00 -and $b[3] -eq 0x00) {
        $o.Encoding = 'UTF-32LE'; $o.BomHex = 'FF FE 00 00'; $bomLen = 4; $enc = New-Object Text.UTF32Encoding($false, $true)
    }
    elseif ($len -ge 4 -and $b[0] -eq 0x00 -and $b[1] -eq 0x00 -and $b[2] -eq 0xFE -and $b[3] -eq 0xFF) {
        $o.Encoding = 'UTF-32BE'; $o.BomHex = '00 00 FE FF'; $bomLen = 4; $enc = New-Object Text.UTF32Encoding($true, $true)
    }
    elseif ($len -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) {
        $o.Encoding = 'UTF-8'; $o.BomHex = 'EF BB BF'; $bomLen = 3; $enc = New-Object Text.UTF8Encoding($true, $true)
    }
    elseif ($len -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) {
        $o.Encoding = 'UTF-16LE'; $o.BomHex = 'FF FE'; $bomLen = 2; $enc = [Text.Encoding]::Unicode
    }
    elseif ($len -ge 2 -and $b[0] -eq 0xFE -and $b[1] -eq 0xFF) {
        $o.Encoding = 'UTF-16BE'; $o.BomHex = 'FE FF'; $bomLen = 2; $enc = [Text.Encoding]::BigEndianUnicode
    }
    else {
        # 无 BOM：严格 UTF-8 试解码；失败即 UNKNOWN，不猜 GBK/UTF-16-无 BOM
        $try = New-Object Text.UTF8Encoding($false, $true)
        try { $text0 = $try.GetString($b); $o.Encoding = 'UTF-8(noBOM)'; $enc = $try }
        catch {
            $o.Encoding = 'UNKNOWN'; $o.Trusted = $false
            $o.Note = 'NOT_VALID_UTF8（无 BOM 且非合法 UTF-8，编码未判定）'
            return [pscustomobject]$o
        }
    }

    # ---- 长度整性检查（用独立标志，别拿 Trusted 当初值判断）----
    $lengthOk = $true
    if ($o.Encoding -eq 'UTF-16LE' -or $o.Encoding -eq 'UTF-16BE') {
        if ((($len - $bomLen) % 2) -ne 0) { $o.Note = 'ODD_BYTE_LENGTH（UTF-16 正文应为偶数长度）'; $lengthOk = $false }
    }
    elseif ($o.Encoding -eq 'UTF-32LE' -or $o.Encoding -eq 'UTF-32BE') {
        if ((($len - $bomLen) % 4) -ne 0) { $o.Note = 'ODD_BYTE_LENGTH（UTF-32 正文应为 4 的整数倍）'; $lengthOk = $false }
    }
    if (-not $lengthOk) { $o.Trusted = $false; return [pscustomobject]$o }
    $o.Trusted = $true

    # ---- 严格解码（UTF-8 带 BOM 也要能抓住 BOM 后非法字节）----
    $text = ''
    try {
        if ($enc -is [Text.UTF8Encoding]) {
            $strict = New-Object Text.UTF8Encoding($false, $true)
            $text = $strict.GetString($b, $bomLen, $len - $bomLen)
        }
        else {
            $text = $enc.GetString($b, $bomLen, $len - $bomLen)
        }
    }
    catch {
        $o.Encoding = 'UNKNOWN'; $o.Trusted = $false; $o.Note = 'NOT_VALID_UTF8（BOM 之后存在非法 UTF-8 字节）'
        return [pscustomobject]$o
    }
    if ($text.Length -gt 0 -and $text[0] -eq [char]0xFEFF) { $text = $text.Substring(1) }

    $crlf = [regex]::Matches($text, "\r\n").Count
    $loneCR = [regex]::Matches($text, "\r(?!\n)").Count
    $loneLF = [regex]::Matches($text, "(?<!\r)\n").Count
    $nlSeq = $crlf + $loneCR + $loneLF
    $lines = 0
    if ($text.Length -gt 0) {
        $endsNL = ($text.EndsWith("`n") -or $text.EndsWith("`r"))
        if ($endsNL) { $lines = $nlSeq } else { $lines = $nlSeq + 1 }
    }
    $o.Chars = $text.Length; $o.Lines = $lines
    $o.Crlf = $crlf; $o.LoneCR = $loneCR; $o.LoneLF = $loneLF
    if ($note -ne '') { $o.Note = $note }
    $o.Trusted = $true
    return [pscustomobject]$o
}

