param(
  [string]$Manifest = 'D:\g22\_newshop\server\_master\Launcher\files.txt',
  [string]$Updates  = 'D:\g22\_newshop\server\_master\updates',
  [long]$ChunkMin   = 8388608
)
$ErrorActionPreference = 'Stop'
# 给已存在的清单行补第 4 字段 C：>=ChunkMin 且同目录存在 <文件>.chunks 的条目。
# 只加不删，不改 size/hash，不动排序；改完必须重签 files.txt.sig 才会生效。
$raw  = [IO.File]::ReadAllText($Manifest)
$nl   = if ($raw -match "`r`n") { "`r`n" } else { "`n" }
$lines = $raw -split "`r`n|`n"
$out = New-Object System.Collections.ArrayList
$added = 0
foreach ($ln in $lines) {
  if ($ln -match '^#' -or $ln.Trim() -eq '') { [void]$out.Add($ln); continue }
  $p = $ln.Split('|')
  if ($p.Length -ge 4) { [void]$out.Add($ln); continue }
  $src = Join-Path $Updates ($p[0].Replace('/','\'))
  if ([int64]$p[1] -ge $ChunkMin -and (Test-Path -LiteralPath ($src + '.chunks'))) {
    [void]$out.Add($ln + '|C'); $added++
  } else { [void]$out.Add($ln) }
}
[IO.File]::WriteAllText($Manifest, ($out -join $nl), (New-Object System.Text.UTF8Encoding($false)))
'新增 C 标记: ' + $added + '   清单: ' + $Manifest + '  ' + (Get-Item $Manifest).Length + ' B'
