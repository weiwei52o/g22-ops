# G22-318 审计：导出各站点关键窗口（只读）
$root = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script'
$in   = 'D:\G22_CENTER\06_Documentation\G22-318\_work\sites.csv'
$out  = 'D:\G22_CENTER\06_Documentation\G22-318\_work\windows.txt'
function Get-Lines([string]$p) {
  $b = [IO.File]::ReadAllBytes($p)
  $t = if ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { [Text.Encoding]::Unicode.GetString($b,2,$b.Length-2) }
       elseif ($b.Length -ge 3 -and $b[0] -eq 0xEF) { [Text.Encoding]::UTF8.GetString($b,3,$b.Length-3) }
       else { [Text.Encoding]::UTF8.GetString($b) }
  return $t -split "`r`n|`n"
}
$sb = New-Object System.Text.StringBuilder
$rows = @(Import-Csv -LiteralPath $in)
foreach ($r in ($rows | Where-Object { $_.函数 -ne 'UseKeepBundleItem' } | Sort-Object { [int]$_.序号 })) {
  $p = Join-Path $root $r.文件
  $L = @(Get-Lines $p)
  $cut = [int]$r.扣减行; $giv = if ($r.发奖行) { [int]$r.发奖行 } else { $cut }
  $from = [Math]::Max(1, [Math]::Min($cut,$giv) - 14)
  $to   = [Math]::Min($L.Count, [Math]::Max($cut,$giv) + 16)
  [void]$sb.AppendLine("########## [$($r.序号)] $($r.文件) :: $($r.函数) 扣=$cut 发=$giv 宿主=$($r.扣减宿主) 判空=$($r.判空或预检)")
  for ($i = $from; $i -le $to; $i++) { [void]$sb.AppendLine(("{0,5}: {1}" -f $i, $L[$i-1])) }
  [void]$sb.AppendLine('')
}
[IO.File]::WriteAllText($out, $sb.ToString(), (New-Object System.Text.UTF8Encoding($false)))
"已导出 -> $out  行数 " + (Get-Content -LiteralPath $out).Count
