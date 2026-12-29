# G22-456 / pack_probe.ps1
# 只读探测 470_SQ.pack 内指定条目，判断 sq00443 是否存在及其值。
# 不打开写入句柄、不修改任何字节；仅 Read + 输出证据。
param(
    [string]$Pack = 'D:\G22_CENTER\02_Client\Client\package\470_SQ.pack',
    [string]$Entry = 'local\xml\ItemDB.china.txt',
    [string]$Loose = 'D:\G22_CENTER\02_Client\Client\data\local\xml\ItemDB.china.txt',
    [string]$Needle = 'sq00443',
    [string]$DumpDecoded = ''
)
$ErrorActionPreference = 'Stop'

# ---- MT19937 变体（与 pack_index.py 一致），用 C# 编译以保证速度 ----
$cs = @'
using System;
public static class G22Mt {
    static uint[] mt = new uint[624];
    static int idx = 624;
    public static void Init(uint seed) {
        uint s = (uint)(((ulong)seed << 7) ^ 0xA9C36DE1UL);
        mt = new uint[624];
        mt[0] = s;
        for (int i = 1; i < 624; i++) {
            uint prev = mt[i - 1];
            mt[i] = (uint)(1812433253u * (prev ^ (prev >> 30)) + (uint)i);
        }
        idx = 624;
    }
    static uint Gen() {
        if (idx >= 624) {
            for (int i = 0; i < 624; i++) {
                uint y = (mt[i] & 0x80000000u) | (mt[(i + 1) % 624] & 0x7FFFFFFFu);
                mt[i] = mt[(i + 397) % 624] ^ (y >> 1) ^ (((y & 1) != 0) ? 0x9908B0DFu : 0u);
            }
            idx = 0;
        }
        uint v = mt[idx]; idx++;
        v ^= v >> 11;
        v ^= (v << 7) & 0x9D2C5680u;
        v ^= (v << 15) & 0xEFC60000u;
        v ^= v >> 18;
        return v;
    }
    public static byte[] Xor(byte[] data, uint seed) {
        Init(seed);
        byte[] o = new byte[data.Length];
        for (int i = 0; i < data.Length; i++) o[i] = (byte)(data[i] ^ (byte)(Gen() & 0xFF));
        return o;
    }
}
'@
if (-not ('G22Mt' -as [type])) { Add-Type -TypeDefinition $cs -Language CSharp }

function Sha([byte[]]$b) { $h = [Security.Cryptography.SHA256]::Create(); ($h.ComputeHash($b) | ForEach-Object { $_.ToString('X2') }) -join '' }
function ShaFile([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }
function Md5Segment([string]$p, [int64]$off, [int]$len) {
    $f = [IO.File]::Open($p, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
    try {
        $f.Position = $off
        $buf = New-Object byte[] $len
        $read = 0
        while ($read -lt $len) {
            $r = $f.Read($buf, $read, $len - $read)
            if ($r -le 0) { break }
            $read += $r
        }
        $md5 = [Security.Cryptography.MD5]::Create()
        (($md5.ComputeHash($buf) | ForEach-Object { $_.ToString('X2') }) -join '')
    } finally { $f.Dispose() }
}

$packInfo = Get-Item -LiteralPath $Pack
"PACK = $Pack"
"SIZE = " + $packInfo.Length
"MTIME = " + $packInfo.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
"PACK_SHA256 = " + (ShaFile $Pack)
""

$fs = [IO.File]::Open($Pack, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
try {
    $br = New-Object IO.BinaryReader($fs)
    $fs.Position = 0
    $magic = [Text.Encoding]::ASCII.GetString($br.ReadBytes(4))
    "MAGIC = $magic"
    $fs.Position = 512
    $lsum = $br.ReadUInt32(); $lh = $br.ReadUInt32(); $blank = $br.ReadUInt32(); $dsize = $br.ReadUInt32()
    $dataStart = 544 + $lh
    "LSUM=$lsum LH=$lh BLANK=$blank DSIZE=$dsize DATA_START=$dataStart"

    $fs.Position = 512
    $hdr = $br.ReadBytes([int]$lh)
    $hdrText = [Text.Encoding]::Latin1.GetString($hdr)
    $namePat = $Entry
    $occ = @()
    $pos = 0
    while ($true) {
        $i = $hdrText.IndexOf($namePat, $pos, [StringComparison]::OrdinalIgnoreCase)
        if ($i -lt 0) { break }
        $occ += $i
        $pos = $i + 1
    }
    "HEADER_OCCURRENCES($namePat) = " + $occ.Count

    $found = @()
    foreach ($i in $occ) {
        $flag = $hdr[$i - 1]
        $nul = [Array]::IndexOf($hdr, [byte]0, $i)
        if ($nul -lt 0) { continue }
        $actualName = [Text.Encoding]::Latin1.GetString($hdr, $i, $nul - $i)
        $nameLen = $nul - $i
        $infoStart = -1; $meta = $null
        for ($q = $nul; $q -lt [Math]::Min($nul + 96, $hdr.Length - 24); $q++) {
            $sd = [BitConverter]::ToUInt32($hdr, $q)
            $zr = [BitConverter]::ToUInt32($hdr, $q + 4)
            $off = [BitConverter]::ToUInt32($hdr, $q + 8)
            $csz = [BitConverter]::ToUInt32($hdr, $q + 12)
            $usz = [BitConverter]::ToUInt32($hdr, $q + 16)
            $isc = [BitConverter]::ToUInt32($hdr, $q + 20)
            if ($zr -ne 0) { continue }
            if ($isc -ne 0 -and $isc -ne 1) { continue }
            if (-not ($csz -gt 0 -and $csz -le $usz -and $usz -le 512MB)) { continue }
            if ($off + $csz -gt $dsize) { continue }
            $gapOk = $true
            for ($k = $nul; $k -lt $q; $k++) { if ($hdr[$k] -ne 0) { $gapOk = $false; break } }
            if (-not $gapOk) { continue }
            $infoStart = $q
            $meta = [pscustomobject]@{ Name = $actualName; NameOffset = $i; Flag = $flag; Seed = $sd; Off = $off; CS = $csz; US = $usz; ISC = $isc; InfoOffset = $q }
            break
        }
        if ($meta) { $found += $meta }
    }
    if ($found.Count -eq 0) { throw "未能在 pack 头中定位条目 $Entry" }

    $e = $found[0]
    "ENTRY_FLAG=0x{0:X2}  SEED={1}  OFF={2}  CS={3}  US={4}  ISC={5}  INFO@={6}" -f $e.Flag, $e.Seed, $e.Off, $e.CS, $e.US, $e.ISC, $e.InfoOffset
    $absOff = [int64]$dataStart + [int64]$e.Off
    "ABS_OFFSET = $absOff"
    "SEGMENT_MD5 = " + (Md5Segment $Pack $absOff $e.CS)

    $fs.Position = $absOff
    $raw = $br.ReadBytes([int]$e.CS)
    "RAW_READ = " + $raw.Length + " bytes  RAW_SHA256 = " + (Sha $raw)

    $payload = $raw
    $decOk = $null
    if ($e.ISC -eq 1) {
        # 先按未加密尝试 zlib；失败再按 seed 解密后重试
        $try = {
            param($bytes)
            try {
                $ms = New-Object IO.MemoryStream(, $bytes)
                $zs = New-Object IO.Compression.ZLibStream($ms, [IO.Compression.CompressionMode]::Decompress)
                $out = New-Object IO.MemoryStream
                $zs.CopyTo($out)
                $zs.Dispose(); $ms.Dispose()
                return $out.ToArray()
            } catch { return $null }
        }
        $plain = & $try $raw
        if ($plain) { "DECODE = zlib(plain)"; $payload = $plain; $decOk = 'PLAIN' }
        else {
            $dec = [G22Mt]::Xor($raw, [uint32]$e.Seed)
            $plain2 = & $try $dec
            if ($plain2) { "DECODE = xor(seed)+zlib"; $payload = $plain2; $decOk = 'XOR' }
            else { "DECODE = FAILED（既非明文 zlib 也非 seed 解密后 zlib）"; $decOk = 'FAIL' }
        }
    } else { "DECODE = raw(isc=0)"; $decOk = 'RAW' }

    if ($DumpDecoded) { [IO.File]::WriteAllBytes($DumpDecoded, $payload); "DECODED_DUMP = $DumpDecoded" }
    "DECODED_BYTES = " + $payload.Length + "  DECODED_SHA256 = " + (Sha $payload)
    "US_MATCH = " + ($payload.Length -eq $e.US)

    $enc = 'utf-16le'
    $txt = [Text.Encoding]::Unicode.GetString($payload)
    if ($txt.IndexOf($Needle) -lt 0) { $txt = [Text.Encoding]::UTF8.GetString($payload); $enc = 'utf-8' }
    "DECODED_TEXT_ENCODING = $enc"
    $lines = $txt -split "`r?`n"
    "DECODED_LINE_COUNT = " + $lines.Count
    $hit = @()
    for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i].Contains($Needle)) { $hit += [pscustomobject]@{ Line = $i + 1; Text = $lines[$i] } } }
    "NEEDLE($Needle)_HITS = " + $hit.Count
    foreach ($h in $hit) { "  L{0}: {1}" -f $h.Line, $h.Text }

    if (Test-Path -LiteralPath $Loose) {
        "LOOSE_FILE = $Loose"
        "LOOSE_SIZE = " + (Get-Item -LiteralPath $Loose).Length
        "LOOSE_SHA256 = " + (ShaFile $Loose)
        "PACK_ENTRY_EQUALS_LOOSE = " + ((Sha $payload) -eq (ShaFile $Loose))
    }
} finally {
    try { $br.Dispose() } catch {}
    $fs.Dispose()
}
