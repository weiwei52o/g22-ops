<#
  G22-450 build_inventory.ps1  (只读)
  用途：全量盘点 D:\G22_CENTER 下 .bat/.cmd 文件，解析内容得出调用对象与危险操作标记，
       并按路径/名称规则给出用途分类。输出 work\bat_raw.csv 供后续汇总。
  只读：仅 Get-ChildItem / Get-Content / Get-FileHash，不写任何被扫描对象。
#>
$ErrorActionPreference = 'Continue'
$Root = 'D:\G22_CENTER'
$Out  = 'D:\G22_CENTER\07_Deploy\G22-450\work\bat_raw.csv'

$dangerPatterns = @(
  @{ Name='DEL_TREE';      Re='(?im)^\s*del\s+.*(/s|/f|/q)' },
  @{ Name='RMDIR_TREE';    Re='(?im)^\s*(rd|rmdir)\s+.*(/s|/q)' },
  @{ Name='FORMAT';        Re='(?im)^\s*format\s+[a-z]:' },
  @{ Name='SHUTDOWN';      Re='(?im)^\s*shutdown\s+/' },
  @{ Name='TASKKILL_FORCE';Re='(?im)^\s*taskkill\b.*/f' },
  @{ Name='NET_STOP';      Re='(?im)^\s*net\s+stop\b' },
  @{ Name='SC_STOP_DELETE';Re='(?im)^\s*sc(\.exe)?\s+(stop|delete)\b' },
  @{ Name='REG_WRITE';     Re='(?im)^\s*reg(\.exe)?\s+(add|delete)\b' },
  @{ Name='ACL_GRANT_ALL'; Re='(?im)^\s*(icacls|cacls)\b.*(/grant|everyone|users:)' },
  @{ Name='TAKEOWN';       Re='(?im)^\s*takeown\b' },
  @{ Name='PS_ENCODED';    Re='(?im)powershell(\.exe)?\s+.*\s-(e|en|enc|encodedcommand)\s' },
  @{ Name='DOWNLOAD_EXEC'; Re='(?im)(certutil\s+-urlcache|bitsadmin\s+/transfer|Invoke-WebRequest|curl\s+.*-o)' },
  @{ Name='FIREWALL_MOD';  Re='(?im)^\s*netsh\s+(advfirewall|firewall)' },
  @{ Name='BCDEDIT';       Re='(?im)^\s*bcdedit\b' }
)

$rows = New-Object System.Collections.Generic.List[object]
$seq = 0
$files = Get-ChildItem -LiteralPath $Root -Recurse -File -ErrorAction SilentlyContinue |
         Where-Object { $_.Extension -in '.bat','.cmd' }
foreach ($f in ($files | Sort-Object FullName)) {
  $seq++
  $rel = $f.FullName.Substring($Root.Length + 1)
  $text = ''
  try { $text = Get-Content -LiteralPath $f.FullName -Raw -ErrorAction Stop } catch { $text = '' }
  $lines = @()
  if ($text) { $lines = $text -split "`r?`n" }

  # 注释剔除后的有效命令行
  $eff = $lines | Where-Object { $_ -and ($_.Trim() -notmatch '^(rem\b|::)') }

  $hits = @()
  foreach ($p in $dangerPatterns) { if ($eff -and ($eff -join "`n") -match $p.Re) { $hits += $p.Name } }

  # 调用对象：行首 token 的可执行名（含 & 调用、start、call）
  $targets = New-Object System.Collections.Generic.HashSet[string]
  foreach ($l in $eff) {
    $t = $l.Trim()
    $t = $t -replace '^(start\s+("[^"]+"|\S+)\s+)?',''
    if ($t -match '^(?:@?echo\s+off|set\s|if\s|goto\s|pause|title\s|cd\s|pushd|popd|cls|exit|color\s|mode\s|chcp|timeout|ping|choice)') { continue }
    if ($l -match '(?i)([A-Za-z]:\\[^"\s]+\.(exe|bat|cmd|ps1))') { [void]$targets.Add($matches[1]) }
    elseif ($l -match '^(?i)\s*(?:start\s+)?"?([^"\\\s]+\.exe)') { [void]$targets.Add($matches[1]) }
    elseif ($l -match '^(?i)\s*([A-Za-z0-9_\-\.]+\.(exe|bat|cmd|ps1))\b') { [void]$targets.Add($matches[1]) }
  }

  $sha = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
  $rows.Add([pscustomobject]@{
    RelPath          = $rel
    Ext              = $f.Extension.TrimStart('.').ToLower()
    Bytes            = $f.Length
    SHA256           = $sha
    LastWriteTime    = $f.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
    LineCount        = $lines.Count
    DangerFlags      = ($hits -join ';')
    InvokedTargets   = (@($targets) | Select-Object -First 6) -join ';'
    NonAsciiName     = ($f.Name -match '[^\x00-\x7F]')
  })
}
$rows | Sort-Object RelPath | Export-Csv -LiteralPath $Out -NoTypeInformation -Encoding UTF8
"scanned=$($rows.Count) -> $Out"