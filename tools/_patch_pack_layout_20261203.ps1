$ErrorActionPreference = 'Stop'
$pack    = 'D:\MabinogiPotato\package\470_SQ.pack'
$newFile = 'D:\MabinogiPotato\data\db\layout2\newcharacter\renewal\newcharacter2renewal.xml'
$entry   = 'db\layout2\newcharacter\renewal\newcharacter2renewal.xml'
$magic   = [uint32]195948570
$rollDir = 'D:\G22_PROJECT_MEMORY\_backups\20261203_194932'

$fs = [IO.File]::Open($pack, 'Open', 'ReadWrite', 'None')
try {
    $hdr = New-Object byte[] 544
    $fs.Read($hdr, 0, 544) | Out-Null
    $idxSize = [BitConverter]::ToUInt32($hdr, 516)
    $fileLen = $fs.Length
    $dataStart = 544 + $idxSize
    $idx = New-Object byte[] $idxSize
    $fs.Position = 544
    [void]$fs.Read($idx, 0, [int]$idxSize)
    $enc = [Text.Encoding]::GetEncoding(28591)

    $i = 0; $hdrPos = -1
    while ($i + 65 -le $idxSize) {
        $t = $idx[$i]
        if ($t -lt 4) { $len = 16 * ($t + 1); $ns = $i + 1; $nl = $len - 1 }
        elseif ($t -eq 4) { $len = 96; $ns = $i + 1; $nl = 95 }
        else { $n7 = [BitConverter]::ToUInt16($idx, $i + 1); $len = $n7 + 5; $ns = $i + 5; $nl = $n7 }
        $name = $enc.GetString($idx, $ns, $nl).TrimEnd([char]0)
        if ($name -ieq $entry) { $hdrPos = $i + $len; break }
        $i += $len + 64
    }
    if ($hdrPos -lt 0) { throw '没找到条目' }

    $h = New-Object byte[] 64
    [Array]::Copy($idx, $hdrPos, $h, 0, 64)
    $oldMarker = [BitConverter]::ToUInt32($h, 0)
    $oldOff    = [BitConverter]::ToUInt32($h, 8)
    $oldSize   = [BitConverter]::ToUInt32($h, 12)
    $oldDc     = [BitConverter]::ToUInt32($h, 16)
    $oldFlag   = [BitConverter]::ToUInt32($h, 20)
    Write-Output ("原条目: marker=$oldMarker off=$oldOff size=$oldSize dc=$oldDc flag=$oldFlag packLen=$fileLen")

    $payload = [IO.File]::ReadAllBytes($newFile)
    $newOff = [uint32]($fileLen - $dataStart)

    # 备份回滚信息 + 原压缩数据
    $hb = ($h | ForEach-Object { $_.ToString('X2') }) -join ''
    "@header;$hdrPos;$hb;$fileLen" | Set-Content -LiteralPath (Join-Path $rollDir 'rollback_pack_entry.txt') -Encoding UTF8
    $fs.Position = $dataStart + $oldOff
    $ob = New-Object byte[] $oldSize
    [void]$fs.Read($ob, 0, [int]$oldSize)
    [IO.File]::WriteAllBytes((Join-Path $rollDir 'orig_entry_payload.bin'), $ob)

    # 追加新数据
    $fs.Position = $fileLen
    $fs.Write($payload, 0, $payload.Length)

    # 改写条目头
    $nh = New-Object byte[] 64
    [Array]::Copy($h, $nh, 64)
    $b = [BitConverter]::GetBytes($magic);            [Array]::Copy($b, 0, $nh, 0, 4)
    $b = [BitConverter]::GetBytes([uint32]0);          [Array]::Copy($b, 0, $nh, 4, 4)
    $b = [BitConverter]::GetBytes($newOff);            [Array]::Copy($b, 0, $nh, 8, 4)
    $b = [BitConverter]::GetBytes([uint32]$payload.Length); [Array]::Copy($b, 0, $nh, 12, 4)
    $b = [BitConverter]::GetBytes([uint32]$payload.Length); [Array]::Copy($b, 0, $nh, 16, 4)
    $b = [BitConverter]::GetBytes([uint32]1);          [Array]::Copy($b, 0, $nh, 20, 4)
    $fs.Position = 544 + $hdrPos
    $fs.Write($nh, 0, 64)

    # 更新尾部数据区长度字段
    $tail = [uint32]($newOff + $payload.Length)
    $fs.Position = 524
    $fs.Write([BitConverter]::GetBytes($tail), 0, 4)
    $fs.Flush()
    Write-Output ("已写入: 新偏移=$newOff 长度=$($payload.Length) 包新长度=" + $fs.Length)
}
finally { $fs.Close() }

# 复核
$fs2 = [IO.File]::Open($pack, 'Open', 'Read', 'ReadWrite')
try {
    $hdr2 = New-Object byte[] 544
    $fs2.Read($hdr2, 0, 544) | Out-Null
    $idxSize2 = [BitConverter]::ToUInt32($hdr2, 516)
    $idx2 = New-Object byte[] $idxSize2
    $fs2.Position = 544
    [void]$fs2.Read($idx2, 0, [int]$idxSize2)
    $enc2 = [Text.Encoding]::GetEncoding(28591)
    $i2 = 0; $hp2 = -1
    while ($i2 + 65 -le $idxSize2) {
        $t = $idx2[$i2]
        if ($t -lt 4) { $len = 16 * ($t + 1); $ns = $i2 + 1; $nl = $len - 1 }
        elseif ($t -eq 4) { $len = 96; $ns = $i2 + 1; $nl = 95 }
        else { $n7 = [BitConverter]::ToUInt16($idx2, $i2 + 1); $len = $n7 + 5; $ns = $i2 + 5; $nl = $n7 }
        $name = $enc2.GetString($idx2, $ns, $nl).TrimEnd([char]0)
        if ($name -ieq $entry) { $hp2 = $i2 + $len; break }
        $i2 += $len + 64
    }
    $h2 = New-Object byte[] 64
    [Array]::Copy($idx2, $hp2, $h2, 0, 64)
    $off2 = [BitConverter]::ToUInt32($h2, 8); $sz2 = [BitConverter]::ToUInt32($h2, 12)
    $fs2.Position = 544 + $idxSize2 + $off2
    $buf = New-Object byte[] $sz2
    [void]$fs2.Read($buf, 0, [int]$sz2)
    $sha = [BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($buf)) -replace '-', ''
    $sha = $sha.ToLower()
    $shaFile = (Get-FileHash -LiteralPath $newFile -Algorithm SHA256).Hash.ToLower()
    Write-Output ("包内复取大小: $sz2B  sha=$sha")
    Write-Output ("磁盘文件大小: " + (Get-Item -LiteralPath $newFile).Length + "B  sha=$shaFile")
    Write-Output ("一致: " + ($sha -eq $shaFile))
    Write-Output ("包当前长度: " + $fs2.Length)
}
finally { $fs2.Close() }
