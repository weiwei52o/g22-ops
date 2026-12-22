$ErrorActionPreference = 'Continue'
$rarList = 'D:\g22\_tools\_rar_list.txt'
$localRoot = 'D:\g22\_newshop\server'
$outFile = 'D:\g22\_tools\_audit_newshop_result.txt'

Add-Type -TypeDefinition @"
using System;
using System.IO;
public static class Crc32Helper {
    static uint[] table;
    static Crc32Helper() {
        table = new uint[256];
        for (uint i = 0; i < 256; i++) {
            uint c = i;
            for (int k = 0; k < 8; k++) c = ((c & 1) != 0) ? (0xEDB88320u ^ (c >> 1)) : (c >> 1);
            table[i] = c;
        }
    }
    public static string Compute(string path) {
        using (FileStream fs = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite, 1048576)) {
            uint crc = 0xFFFFFFFFu;
            byte[] buf = new byte[1048576];
            int n;
            while ((n = fs.Read(buf, 0, buf.Length)) > 0) {
                for (int i = 0; i < n; i++) crc = table[(crc ^ buf[i]) & 0xFF] ^ (crc >> 8);
            }
            crc ^= 0xFFFFFFFFu;
            return crc.ToString("X8");
        }
    }
}
"@

$sw = [Diagnostics.Stopwatch]::StartNew()
$arc = New-Object 'System.Collections.Generic.Dictionary[string,object]' ([StringComparer]::OrdinalIgnoreCase)
$cur = $null; $sz = 0
$reader = [IO.File]::OpenText($rarList)
while ($null -ne ($line = $reader.ReadLine())) {
    if ($line.StartsWith('Path = ')) { $cur = $line.Substring(7) }
    elseif ($cur -and $line.StartsWith('Size = ')) { $sz = [int64]$line.Substring(7) }
    elseif ($cur -and $line.StartsWith('CRC = ')) {
        if ($cur.StartsWith('server\')) {
            $rel = $cur.Substring(7)
            $arc[$rel] = [pscustomobject]@{ Size = $sz; Crc = $line.Substring(6) }
        }
        $cur = $null
    }
}
$reader.Close()
"[1] 归档条目(server\ 下): $($arc.Count)  用时 $([math]::Round($sw.Elapsed.TotalSeconds,0))s" | Out-File $outFile -Encoding utf8

$localOnly = New-Object System.Collections.Generic.List[string]
$sizeDiff = New-Object System.Collections.Generic.List[string]
$contentDiff = New-Object System.Collections.Generic.List[string]
$matched = 0; $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)

$files = Get-ChildItem $localRoot -Recurse -File -ErrorAction SilentlyContinue
"[2] 本地文件数: $($files.Count)" | Out-File $outFile -Encoding utf8 -Append
$i = 0
foreach ($f in $files) {
    $i++
    $rel = $f.FullName.Substring($localRoot.Length).TrimStart('\')
    $seen.Add($rel) | Out-Null
    if (-not $arc.ContainsKey($rel)) { $localOnly.Add("$rel|$($f.Length)|$($f.LastWriteTime.ToString('yyyy-MM-dd HH:mm'))"); continue }
    $a = $arc[$rel]
    if ($a.Size -ne $f.Length) { $sizeDiff.Add("$rel|本地$($f.Length)|归档$($a.Size)"); continue }
    try { $c = [Crc32Helper]::Compute($f.FullName) } catch { $contentDiff.Add("$rel|读取失败|$($_.Exception.Message)"); continue }
    if ($c -ne $a.Crc) { $contentDiff.Add("$rel|本地CRC$c|归档$($a.Crc)") } else { $matched++ }
    if ($i % 5000 -eq 0) { "[..] $i / $($files.Count)  用时 $([math]::Round($sw.Elapsed.TotalSeconds,0))s" | Out-File $outFile -Encoding utf8 -Append }
}

$missingLocal = New-Object System.Collections.Generic.List[string]
foreach ($k in $arc.Keys) { if (-not $seen.Contains($k)) { $missingLocal.Add("$k|$($arc[$k].Size)") } }

"===== 结果 =====" | Out-File $outFile -Encoding utf8 -Append
"完全一致文件: $matched" | Out-File $outFile -Encoding utf8 -Append
"内容不同: $($contentDiff.Count)" | Out-File $outFile -Encoding utf8 -Append
"大小不同: $($sizeDiff.Count)" | Out-File $outFile -Encoding utf8 -Append
"本地多出(归档没有): $($localOnly.Count)" | Out-File $outFile -Encoding utf8 -Append
"归档有本地缺: $($missingLocal.Count)" | Out-File $outFile -Encoding utf8 -Append
"总用时 $([math]::Round($sw.Elapsed.TotalMinutes,1)) 分钟" | Out-File $outFile -Encoding utf8 -Append
'' | Out-File $outFile -Encoding utf8 -Append
'--- 内容不同 ---' | Out-File $outFile -Encoding utf8 -Append
$contentDiff | Out-File $outFile -Encoding utf8 -Append
'--- 大小不同 ---' | Out-File $outFile -Encoding utf8 -Append
$sizeDiff | Out-File $outFile -Encoding utf8 -Append
'--- 本地多出 ---' | Out-File $outFile -Encoding utf8 -Append
$localOnly | Out-File $outFile -Encoding utf8 -Append
'--- 归档有本地缺 ---' | Out-File $outFile -Encoding utf8 -Append
$missingLocal | Out-File $outFile -Encoding utf8 -Append
"DONE" | Out-File $outFile -Encoding utf8 -Append