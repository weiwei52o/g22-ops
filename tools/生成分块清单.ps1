param(
  [string]$Updates = 'D:\g22\_newshop\server\_master\updates',
  [int]$BlockSize = 1048576,
  [long]$MinBytes = 8388608,
  [switch]$Force
)
$ErrorActionPreference = 'Stop'
# 为 >= MinBytes 的文件生成 <文件>.chunks（分块 MD5 清单），供启动器做“只下改动块”的增量更新。
# 行格式: offset length md5hex   （offset/length 十进制，md5 为该块原始字节的 MD5）

$md5 = [System.Security.Cryptography.MD5]::Create()
$made = 0; $skipped = 0; $bytes = 0
foreach ($f in (Get-ChildItem -LiteralPath $Updates -Recurse -File)) {
  if ($f.Name -like '*.chunks' -or $f.Name -like '*.bak*' -or $f.Name -like '*.old' -or $f.Name -like '*.tmp' -or $f.Name -like '*.pending') { continue }
  if ($f.Length -lt $MinBytes) { continue }
  $out = $f.FullName + '.chunks'
  if (-not $Force -and (Test-Path -LiteralPath $out)) {
    $ci = Get-Item -LiteralPath $out
    if ($ci.LastWriteTime -ge $f.LastWriteTime) { $skipped++; continue }
  }
  $sb = New-Object System.Text.StringBuilder
  $fs = [System.IO.File]::Open($f.FullName, 'Open', 'Read', 'Read')
  try {
    $buf = New-Object byte[] $BlockSize
    $off = 0L
    while ($true) {
      $n = 0
      while ($n -lt $BlockSize) {
        $r = $fs.Read($buf, $n, $BlockSize - $n)
        if ($r -le 0) { break }
        $n += $r
      }
      if ($n -le 0) { break }
      $h = $md5.ComputeHash($buf, 0, $n)
      [void]$sb.Append($off).Append(' ').Append($n).Append(' ').Append([BitConverter]::ToString($h).Replace('-','').ToLowerInvariant()).Append("`n")
      $off += $n
      if ($n -lt $BlockSize) { break }
    }
  } finally { $fs.Close() }
  [System.IO.File]::WriteAllText($out, $sb.ToString(), (New-Object System.Text.UTF8Encoding($false)))
  # 让 .chunks 的时间戳不早于源文件，避免下次误重算
  (Get-Item -LiteralPath $out).LastWriteTime = (Get-Date)
  $made++; $bytes += [int64]$sb.Length
  Write-Host ("[chunks] {0}  {1} MB  blocks={2}" -f $f.Name, [math]::Round($f.Length/1MB,1), [math]::Ceiling($f.Length / [double]$BlockSize))
}
$md5.Dispose()
'生成: ' + $made + '  跳过(已是最新): ' + $skipped + '  清单合计KB: ' + [math]::Round($bytes/1KB,1)
